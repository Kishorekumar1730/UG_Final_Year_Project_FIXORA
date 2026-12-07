"""
FIXORA Database Seeder for Development & Academic Demonstration.
Populates standard Phase-I service categories and catalogue items idempotently.
"""
from decimal import Decimal
from app.core.database import SessionLocal
from app.models.service import ServiceCategory, ServiceItem
from app.core.logging import logger

SEED_CATEGORIES = [
    {
        "slug": "vehicle-breakdown",
        "name": "Vehicle Breakdown & Roadside Assistance",
        "description": "On-demand emergency automobile mechanics, puncture repair, and jumpstart services.",
        "display_order": 1,
        "items": [
            {
                "slug": "car-puncture-repair",
                "name": "Car Tyre Puncture / Spare Swap",
                "description": "On-site tubeless tyre puncture repair or wheel swap with spare tyre.",
                "base_price": Decimal("250.00"),
                "estimated_duration_minutes": 30,
                "is_emergency_supported": True
            },
            {
                "slug": "battery-jumpstart",
                "name": "Battery Jumpstart & Voltage Check",
                "description": "Heavy-duty jumpstart cables, battery alternator voltage test, terminal cleaning.",
                "base_price": Decimal("350.00"),
                "estimated_duration_minutes": 25,
                "is_emergency_supported": True
            },
            {
                "slug": "brake-clutch-triage",
                "name": "Brake & Clutch Diagnostic Triage",
                "description": "Emergency roadside inspection of brake pads, fluid leakage, and clutch wire adjustment.",
                "base_price": Decimal("450.00"),
                "estimated_duration_minutes": 45,
                "is_emergency_supported": True
            },
            {
                "slug": "car-breakdown-assistance",
                "name": "Car Breakdown Assistance",
                "description": "Emergency roadside towing triage, engine stall diagnostics, and emergency recovery.",
                "base_price": Decimal("550.00"),
                "estimated_duration_minutes": 45,
                "is_emergency_supported": True
            },
            {
                "slug": "two-wheeler-repair",
                "name": "Two-Wheeler Repair",
                "description": "On-spot scooter and motorcycle starting trouble, spark plug, chain, and puncture repair.",
                "base_price": Decimal("220.00"),
                "estimated_duration_minutes": 30,
                "is_emergency_supported": True
            }
        ]
    },
    {
        "slug": "electrical-services",
        "name": "Electrical & Wiring Services",
        "description": "Certified residential electricians for emergency power failure, switchgear, and rewiring.",
        "display_order": 2,
        "items": [
            {
                "slug": "short-circuit-triage",
                "name": "Short Circuit & Power Tripping Triage",
                "description": "MCB trip troubleshooting, earth leakage detection, and burnt socket replacement.",
                "base_price": Decimal("300.00"),
                "estimated_duration_minutes": 40,
                "is_emergency_supported": True
            },
            {
                "slug": "ceiling-fan-repair",
                "name": "Ceiling Fan Repair & Capacitor Swap",
                "description": "Winding inspection, bearing lubrication, and regulator/capacitor replacement.",
                "base_price": Decimal("200.00"),
                "estimated_duration_minutes": 35,
                "is_emergency_supported": False
            },
            {
                "slug": "electrical-repair",
                "name": "Electrical Repair & Wiring Check",
                "description": "Residential switchboard repair, socket replacement, inverter wiring, and fault diagnostics.",
                "base_price": Decimal("280.00"),
                "estimated_duration_minutes": 40,
                "is_emergency_supported": True
            }
        ]
    },
    {
        "slug": "plumbing-services",
        "name": "Plumbing & Water Systems",
        "description": "Expert plumbers for pipe bursts, bathroom leakage, tap replacements, and drainage.",
        "display_order": 3,
        "items": [
            {
                "slug": "pipe-leakage-fix",
                "name": "Emergency Pipe Burst / Leakage Fix",
                "description": "Rapid sealing of PVC/CPVC water pipe bursts and joint replacement.",
                "base_price": Decimal("280.00"),
                "estimated_duration_minutes": 45,
                "is_emergency_supported": True
            },
            {
                "slug": "tap-valve-replacement",
                "name": "Tap & Concealed Valve Replacement",
                "description": "Spindle repair, mixer tap installation, and main control valve replacement.",
                "base_price": Decimal("220.00"),
                "estimated_duration_minutes": 30,
                "is_emergency_supported": False
            }
        ]
    },
    {
        "slug": "home-appliances",
        "name": "Major Home Appliances Repair",
        "description": "Diagnostic repair of air conditioners, refrigerators, and washing machines.",
        "display_order": 4,
        "items": [
            {
                "slug": "ac-water-leakage",
                "name": "AC Water Leakage & Deep Coil Cleaning",
                "description": "Drain pipe unblocking, indoor coil wash, and refrigerant pressure check.",
                "base_price": Decimal("499.00"),
                "estimated_duration_minutes": 60,
                "is_emergency_supported": False
            },
            {
                "slug": "refrigerator-cooling-check",
                "name": "Refrigerator Compressor & Cooling Triage",
                "description": "Thermostat testing, defrost timer check, and compressor relay replacement.",
                "base_price": Decimal("450.00"),
                "estimated_duration_minutes": 50,
                "is_emergency_supported": False
            },
            {
                "slug": "washing-machine-repair",
                "name": "Washing Machine Repair",
                "description": "Front/top load drum, inlet valve, drain pump, and spin motor diagnostic repair.",
                "base_price": Decimal("420.00"),
                "estimated_duration_minutes": 50,
                "is_emergency_supported": False
            }
        ]
    }
]


def seed_database():
    """Seeds service categories and catalogue items idempotently."""
    db = SessionLocal()
    try:
        categories_seeded = 0
        items_seeded = 0
        
        for cat_data in SEED_CATEGORIES:
            existing_cat = db.query(ServiceCategory).filter_by(slug=cat_data["slug"]).first()
            if not existing_cat:
                cat = ServiceCategory(
                    slug=cat_data["slug"],
                    name=cat_data["name"],
                    description=cat_data["description"],
                    display_order=cat_data["display_order"]
                )
                db.add(cat)
                db.flush()
                categories_seeded += 1
            else:
                cat = existing_cat
                
            for item_data in cat_data["items"]:
                existing_item = db.query(ServiceItem).filter_by(slug=item_data["slug"]).first()
                if not existing_item:
                    item = ServiceItem(
                        category_id=cat.id,
                        slug=item_data["slug"],
                        name=item_data["name"],
                        description=item_data["description"],
                        base_price=item_data["base_price"],
                        estimated_duration_minutes=item_data["estimated_duration_minutes"],
                        is_emergency_supported=item_data["is_emergency_supported"]
                    )
                    db.add(item)
                    items_seeded += 1
                    
        db.commit()
        logger.info(f"Seeding completed successfully: {categories_seeded} categories added, {items_seeded} service items added.")
        print(f"Seeding complete! {categories_seeded} new categories, {items_seeded} new service items.")
    except Exception as e:
        db.rollback()
        logger.error(f"Seeding failed: {str(e)}")
        print(f"Seeding error: {e}")
    finally:
        db.close()


if __name__ == "__main__":
    seed_database()
