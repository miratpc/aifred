import enum

class Role(str, enum.Enum):
    admin = "admin"
    user = "user"
    mod = "mod"

class Status(str, enum.Enum):
    banned = "banned"
    active = "active"
    suspended = "suspended"

class MetricType(str, enum.Enum):
    weight = "weight" # in kg
    # height is defined in the User model and bmi is calculated when needed
    bicep_circumference = "bicepCircumference" # in cm
    waist_circumference = "waistCircumference" # in cm
    hip_circumference = "hipCircumference" # in cm
    thigh_circumference = "thighCircumference" # in cm
    bodyWaterPercentage = "bodyWaterPercentage" # in percentage
    muscleMass = "muscleMass" # in kg
    boneMass = "boneMass" # in kg
    visceralFat = "visceralFat" # in kg
    burnedCalories = "burnedCalories" # in kcal
    bodyFatPercentage = "bodyFatPercentage" # in percentage
    vision_health = "vision_health" # in percentage
    vision_fat = "vision_fat" # in percentage
    vision_muscle = "vision_muscle" # in percentage

metric_unit_map = {
    MetricType.weight: "kg",
    MetricType.bicep_circumference: "cm",
    MetricType.waist_circumference: "cm",
    MetricType.hip_circumference: "cm",
    MetricType.thigh_circumference: "cm",
    MetricType.bodyWaterPercentage: "%",
    MetricType.muscleMass: "kg",
    MetricType.boneMass: "kg",
    MetricType.visceralFat: "kg",
    MetricType.burnedCalories: "kcal",
    MetricType.bodyFatPercentage: "%",
    MetricType.vision_health: "%",
    MetricType.vision_fat: "%",
    MetricType.vision_muscle: "%",
}

metric_min_max_map = {
    MetricType.weight: (20, 500),
    MetricType.bicep_circumference: (0, 100),
    MetricType.waist_circumference: (0, 200),
    MetricType.hip_circumference: (0, 200),
    MetricType.thigh_circumference: (0, 100),
    MetricType.bodyWaterPercentage: (0, 100),
    MetricType.muscleMass: (0, 500),
    MetricType.boneMass: (0, 500),
    MetricType.visceralFat: (0, 100),
    MetricType.burnedCalories: (0, 10000),
    MetricType.bodyFatPercentage: (0, 100),
    MetricType.vision_health: (0, 100),
    MetricType.vision_fat: (0, 100),
    MetricType.vision_muscle: (0, 100),
}

metric_emoji_map = {
    MetricType.weight: "⚖️",
    MetricType.bicep_circumference: "💪",
    MetricType.waist_circumference: "👖",
    MetricType.hip_circumference: "👗",
    MetricType.thigh_circumference: "🦵",
    MetricType.bodyWaterPercentage: "💧",
    MetricType.muscleMass: "💪",
    MetricType.boneMass: "🦴",
    MetricType.visceralFat: "🍔",
    MetricType.burnedCalories: "🔥",
    MetricType.bodyFatPercentage: "🍔",
    MetricType.vision_health: "👁️‍🗨️",
    MetricType.vision_fat: "👁️‍🗨️",
    MetricType.vision_muscle: "👁️‍🗨️",
}
