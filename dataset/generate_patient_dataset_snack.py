import pandas as pd
import numpy as np
import random

# Veri oluşturma için bazı referans değerler
np.random.seed(42)

# Hasta sayısı
num_patients = 20000

# Hasta ID'leri
patient_ids = [f"P{str(i).zfill(4)}" for i in range(1, num_patients + 1)]

# Yaş dağılımı (18-70 yaş arası)
ages = np.random.randint(18, 70, size=num_patients)

# Cinsiyet dağılımı
genders = np.random.choice(["Male", "Female"], size=num_patients)

# Boy ve kilo değerleri (ortalama değerlerle uyumlu olacak şekilde)
heights = np.random.normal(loc=170, scale=10, size=num_patients).astype(int)
weights = np.random.normal(loc=75, scale=25, size=num_patients).astype(int)

# BMI hesaplama
bmis = (weights / ((heights / 100) ** 2)).round(1)

def assign_disease(age, bmi):
    if age < 30:
        if bmi >= 30:
            return "Obesity"
        else:
            return np.random.choice(["Kidney Disease"], p=[1.0])
    elif 30 <= age < 50:
        if bmi >= 30:
            return np.random.choice(["Obesity", "Hypertension", "Diabetes"], p=[0.5, 0.3, 0.2])
        else:
            return np.random.choice(["Hypertension", "Kidney Disease", "Diabetes"], p=[0.4, 0.3, 0.3])
    else:
        if bmi >= 30:
            return np.random.choice(["Obesity", "Heart Disease", "Hypertension", "Diabetes"], p=[0.3, 0.3, 0.2, 0.2])
        else:
            return np.random.choice(["Heart Disease", "Hypertension", "Kidney Disease"], p=[0.4, 0.3, 0.3])

disease_types = [assign_disease(ages[i], bmis[i]) for i in range(num_patients)]

# Şiddet seviyesi
def assign_severity(disease):
    if disease == "Obesity":
        return np.random.choice(["Mild", "Moderate"], p=[0.6, 0.4])
    elif disease == "Heart Disease":
        return np.random.choice(["Moderate", "Severe"], p=[0.4, 0.6])
    elif disease == "Kidney Disease":
        return np.random.choice(["Mild", "Moderate", "Severe"], p=[0.3, 0.4, 0.3])
    else:
        return np.random.choice(["Mild", "Moderate", "Severe"], p=[0.4, 0.4, 0.2])

severity_levels = [assign_severity(d) for d in disease_types]


# Fiziksel aktivite seviyesi
def assign_activity_level(bmi):
    if bmi >= 30:
        return np.random.choice(["Low", "Moderate"], p=[0.7, 0.3])
    elif 25 <= bmi < 30:
        return np.random.choice(["Low", "Moderate", "High"], p=[0.4, 0.4, 0.2])
    else:
        return np.random.choice(["Moderate", "High"], p=[0.5, 0.5])

physical_activity_levels = [assign_activity_level(bmi) for bmi in bmis]


# Günlük kalori alımını BMI ve fiziksel aktivite seviyesine göre hesaplama
def get_caloric_intake(bmi, pal):
    if bmi < 18.5:
        # Zayıf
        if pal == "Low":
            return np.random.randint(1800, 2000)
        elif pal == "Moderate":
            return np.random.randint(2000, 2200)
        else:
            return np.random.randint(2200, 2500)
    elif 18.5 <= bmi < 25:
        # Normal
        if pal == "Low":
            return np.random.randint(2000, 2200)
        elif pal == "Moderate":
            return np.random.randint(2200, 2500)
        else:
            return np.random.randint(2500, 2800)
    elif 25 <= bmi < 30:
        # Fazla kilolu
        if pal == "Low":
            return np.random.randint(1600, 1900)
        elif pal == "Moderate":
            return np.random.randint(1800, 2100)
        else:
            return np.random.randint(2000, 2300)
    else:
        # Obez
        if pal == "Low":
            return np.random.randint(1400, 1700)
        elif pal == "Moderate":
            return np.random.randint(1600, 1900)
        else:
            return np.random.randint(1800, 2100)

# Yeni kalori verisi oluşturuluyor
daily_caloric_intake = [
    get_caloric_intake(bmis[i], physical_activity_levels[i]) for i in range(num_patients)
]


# Hastalık türüne göre her öğün için 3-4 farklı yemek çeşidi (Snack eklenmiş)
meal_options = {
    "Hypertension": {
        "Breakfast": [
            "Oatmeal with banana and walnuts, herbal tea",
            "Whole grain toast with low-fat cheese, cucumber, and tomato",
            "Scrambled eggs with spinach and whole wheat bread",
            "Greek yogurt with almonds and flaxseeds"
        ],
        "Snack": [
            "A handful of unsalted almonds and green tea",
            "Greek yogurt with chia seeds",
            "Apple slices with peanut butter",
            "Carrot and cucumber sticks with hummus"
        ],
        "Lunch": [
            "Grilled salmon with quinoa and steamed spinach",
            "Baked chicken with sweet potatoes and roasted vegetables",
            "Vegetable stir-fry with tofu and brown rice",
            "Lentil soup with whole wheat crackers"
        ],
        "Dinner": [
            "Steamed chicken with mixed vegetables and brown rice",
            "Vegetable stew with quinoa and olive oil dressing",
            "Grilled turkey breast with roasted carrots and wild rice",
            "Spinach and chickpea curry with whole grain pita"
        ]
    },
    "Diabetes": {
        "Breakfast": [
            "Whole grain toast with avocado and boiled eggs",
            "Chia pudding with almond milk and cinnamon",
            "Greek yogurt with berries and walnuts",
            "Oatmeal with peanut butter and sliced apple"
        ],
        "Snack": [
            "A handful of mixed nuts and an apple",
            "Greek yogurt with walnuts",
            "Almonds and dark chocolate pieces",
            "Cottage cheese with flaxseeds and strawberries"
        ],
        "Lunch": [
            "Grilled turkey with roasted Brussels sprouts and quinoa",
            "Lentil soup with whole wheat bread and a fresh salad",
            "Stir-fried tofu with zucchini and brown rice",
            "Chicken and vegetable stir-fry with whole grain noodles"
        ],
        "Dinner": [
            "Baked salmon with quinoa and steamed asparagus",
            "Vegetable stir-fry with tofu and wild rice",
            "Turkey meatballs with tomato sauce and whole wheat pasta",
            "Grilled chicken with a quinoa salad and roasted veggies"
        ]
    },
    "Heart Disease": {
        "Breakfast": [
            "Scrambled egg whites with whole wheat toast and fruit smoothie",
            "Oatmeal with walnuts and chia seeds",
            "Greek yogurt with flaxseeds and mixed berries",
            "Avocado toast with poached eggs"
        ],
        "Snack": [
            "A handful of walnuts and green tea",
            "Carrot sticks with hummus",
            "Low-fat cheese with whole grain crackers",
            "Herbal tea with almonds"
        ],
        "Lunch": [
            "Grilled salmon with a mixed green salad and olive oil dressing",
            "Roasted chickpeas with quinoa and kale salad",
            "Brown rice with grilled turkey and steamed broccoli",
            "Vegetable soup with whole wheat crackers and hummus"
        ],
        "Dinner": [
            "Grilled tofu with roasted sweet potatoes and green beans",
            "Vegetable curry with brown rice and coconut milk",
            "Baked trout with quinoa and roasted Brussels sprouts",
            "Spinach and lentil stew with whole wheat bread"
        ]
    },
    "Kidney Disease": {
        "Breakfast": [
            "Rice porridge with sliced pear and honey",
            "Whole grain cereal with almond milk and banana",
            "Vegetable smoothie with unsweetened coconut water",
            "Mashed sweet potatoes with cinnamon"
        ],
        "Snack": [
            "A handful of unsalted almonds",
            "Low-sodium rice cakes with peanut butter",
            "Yogurt with blueberries",
            "Coconut water with chia seeds"
        ],
        "Lunch": [
            "Stir-fried tofu with zucchini and white rice",
            "Vegetable soup with quinoa and fresh herbs",
            "Grilled mushrooms with roasted carrots and steamed rice",
            "Lentil and spinach curry with flatbread"
        ],
        "Dinner": [
            "Steamed vegetables with a small portion of baked fish",
            "Grilled eggplant with brown rice and tahini dressing",
            "Vegetable stir-fry with chickpeas and couscous",
            "Miso soup with rice noodles and bok choy"
        ]
    },
    "Obesity": {
        "Breakfast": [
            "Scrambled eggs with spinach and whole wheat wrap",
            "Greek yogurt with granola and berries",
            "Protein smoothie with banana and almond milk",
            "Low-fat cottage cheese with cucumber and tomatoes"
        ],
        "Snack": [
            "A handful of almonds and green tea",
            "Boiled eggs with hummus",
            "Greek yogurt with flaxseeds",
            "Protein bar with nuts"
        ],
        "Lunch": [
            "Grilled chicken breast with quinoa and steamed broccoli",
            "Turkey and vegetable stir-fry with whole wheat noodles",
            "Lentil and chickpea salad with roasted peppers",
            "Baked salmon with a spinach and avocado salad"
        ],
        "Dinner": [
            "Roasted turkey breast with sweet potatoes and greens",
            "Vegetable stir-fry with tofu and wild rice",
            "Grilled fish with a side of steamed green beans and brown rice",
            "Mushroom and spinach omelet with a whole grain toast"
        ]
    }
}

# Yeni diyet listesi oluşturma
diet_recommendations = []
for i in range(num_patients):
    disease = disease_types[i]
    diet_plan = f"- Breakfast: {random.choice(meal_options[disease]['Breakfast'])}\n"
    diet_plan += f"- Snack: {random.choice(meal_options[disease]['Snack'])}\n"
    diet_plan += f"- Lunch: {random.choice(meal_options[disease]['Lunch'])}\n"
    diet_plan += f"- Dinner: {random.choice(meal_options[disease]['Dinner'])}\n"
    diet_recommendations.append(diet_plan)

# DataFrame oluşturma
df_large = pd.DataFrame({
    "PatientID": patient_ids,
    "Age": ages,
    "Gender": genders,
    "Height": heights,
    "Weight": weights,
    "BMI": bmis,
    "DiseaseType": disease_types,
    "SeverityLevel": severity_levels,
    "PhysicalActivityLevel": physical_activity_levels,
    "DailyCaloricIntake": daily_caloric_intake,
    "DietRecommendations": diet_recommendations
})

# Dosya kaydetme
file_path_snack = "patient_health_dataset_2000_snack.csv"
df_large.to_csv(file_path_snack, index=False)
