from odoo import api, fields, models


class TransportFuelLog(models.Model):
    _name = "transport.fuel.log"
    _description = "Transport Fuel Log"
    _order = "date desc"

    delivery_order_id = fields.Many2one(
        "transport.delivery.order",
        string="Delivery Order",
    )
    vehicle_id = fields.Many2one(
        "fleet.vehicle",
        string="Vehicle",
        required=True,
    )
    driver_id = fields.Many2one("hr.employee", string="Driver")
    date = fields.Date(required=True, default=fields.Date.today)
    liters = fields.Float(string="Liters", required=True)
    price_per_liter = fields.Float(string="Price/Liter", default=1.5)
    cost = fields.Float(string="Total Cost", compute="_compute_cost", store=True)
    odometer = fields.Float(string="Odometer (km)")
    station = fields.Char(string="Gas Station")
    notes = fields.Text()

    @api.depends("liters", "price_per_liter")
    def _compute_cost(self):
        for rec in self:
            rec.cost = rec.liters * rec.price_per_liter
