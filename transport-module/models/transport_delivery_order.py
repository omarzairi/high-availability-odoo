from odoo import _, api, fields, models
from odoo.exceptions import ValidationError


class TransportDeliveryOrder(models.Model):
    _name = "transport.delivery.order"
    _description = "Transport Delivery Order"
    _inherit = ["mail.thread", "mail.activity.mixin"]
    _order = "date_planned desc, id desc"

    name = fields.Char(
        string="Reference",
        required=True,
        copy=False,
        readonly=True,
        default=lambda self: _("New"),
    )
    partner_id = fields.Many2one(
        "res.partner",
        string="Customer",
        required=True,
        tracking=True,
    )
    route_id = fields.Many2one(
        "transport.route",
        string="Route",
        required=True,
        tracking=True,
    )
    driver_id = fields.Many2one(
        "hr.employee",
        string="Driver",
        tracking=True,
    )
    vehicle_id = fields.Many2one(
        "fleet.vehicle",
        string="Vehicle",
        tracking=True,
    )
    sale_order_id = fields.Many2one(
        "sale.order",
        string="Sale Order",
    )
    date_planned = fields.Datetime(
        string="Planned Date",
        required=True,
        default=fields.Datetime.now,
        tracking=True,
    )
    date_departed = fields.Datetime(string="Departure Date", tracking=True)
    date_delivered = fields.Datetime(string="Delivery Date", tracking=True)
    cargo_description = fields.Text(string="Cargo Description")
    cargo_weight_kg = fields.Float(string="Cargo Weight (kg)")
    state = fields.Selection(
        [
            ("draft", "Draft"),
            ("confirmed", "Confirmed"),
            ("in_transit", "In Transit"),
            ("delivered", "Delivered"),
            ("cancelled", "Cancelled"),
        ],
        default="draft",
        required=True,
        tracking=True,
    )
    notes = fields.Text()
    fuel_log_ids = fields.One2many(
        "transport.fuel.log", "delivery_order_id", string="Fuel Logs",
    )
    total_fuel_cost = fields.Float(
        compute="_compute_total_fuel_cost", string="Total Fuel Cost",
    )
    origin_city = fields.Char(related="route_id.origin_city", store=True)
    destination_city = fields.Char(related="route_id.destination_city", store=True)
    distance_km = fields.Float(related="route_id.distance_km")
    company_id = fields.Many2one(
        "res.company",
        default=lambda self: self.env.company,
    )

    @api.model_create_multi
    def create(self, vals_list):
        for vals in vals_list:
            if vals.get("name", _("New")) == _("New"):
                vals["name"] = (
                    self.env["ir.sequence"].next_by_code("transport.delivery.order")
                    or _("New")
                )
        return super().create(vals_list)

    def _compute_total_fuel_cost(self):
        for rec in self:
            rec.total_fuel_cost = sum(rec.fuel_log_ids.mapped("cost"))

    def action_confirm(self):
        self.write({"state": "confirmed"})

    def action_depart(self):
        for rec in self:
            if not rec.driver_id or not rec.vehicle_id:
                raise ValidationError(
                    _("Assign a driver and vehicle before departure.")
                )
        self.write({
            "state": "in_transit",
            "date_departed": fields.Datetime.now(),
        })

    def action_deliver(self):
        self.write({
            "state": "delivered",
            "date_delivered": fields.Datetime.now(),
        })

    def action_cancel(self):
        self.write({"state": "cancelled"})

    def action_reset_draft(self):
        self.write({"state": "draft"})
