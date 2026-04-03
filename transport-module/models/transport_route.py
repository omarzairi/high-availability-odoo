from odoo import api, fields, models


class TransportRoute(models.Model):
    _name = "transport.route"
    _description = "Transport Route"
    _order = "name"

    name = fields.Char(compute="_compute_name", store=True, readonly=False)
    origin_city = fields.Char(required=True)
    destination_city = fields.Char(required=True)
    distance_km = fields.Float(string="Distance (km)", required=True)
    estimated_duration = fields.Float(
        string="Estimated Duration (hours)",
        help="Estimated travel time in hours",
    )
    toll_cost = fields.Float(string="Toll Cost")
    fuel_cost_estimate = fields.Float(
        string="Fuel Cost Estimate",
        compute="_compute_fuel_cost",
        store=True,
    )
    active = fields.Boolean(default=True)
    delivery_order_ids = fields.One2many(
        "transport.delivery.order", "route_id", string="Delivery Orders",
    )
    delivery_count = fields.Integer(
        compute="_compute_delivery_count", string="Deliveries",
    )

    # Average fuel consumption: 30L/100km for trucks, ~1.5 TND/L
    FUEL_RATE = 0.45  # TND per km

    @api.depends("origin_city", "destination_city")
    def _compute_name(self):
        for rec in self:
            if rec.origin_city and rec.destination_city:
                rec.name = f"{rec.origin_city} → {rec.destination_city}"
            elif not rec.name:
                rec.name = "New Route"

    @api.depends("distance_km")
    def _compute_fuel_cost(self):
        for rec in self:
            rec.fuel_cost_estimate = rec.distance_km * self.FUEL_RATE

    def _compute_delivery_count(self):
        for rec in self:
            rec.delivery_count = len(rec.delivery_order_ids)
