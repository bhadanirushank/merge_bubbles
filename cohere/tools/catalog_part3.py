# -*- coding: utf-8 -*-
"""
Part 3 of the curated Merge Bubbles Category & Word Bank:
Sports, Games, Travel, Places, Geography, Tech, Shopping, Money, Holidays, Verbs, Stories (~260 categories).
Tuple format: (id, title, domain, exclusive_group, tier, words)
"""

CATEGORIES_PART3 = [
    # --- SPORTS, FITNESS & GAMES (sports) ---
    ("sports_popular", "Sports", "sports", "sports", "easy", ["Football", "Tennis", "Cricket", "Basketball", "Baseball", "Soccer", "Volleyball", "Golf"]),
    ("water_sports", "Water Sports", "sports", "water_sports", "easy", ["Swimming", "Surfing", "Diving", "Rowing", "Kayaking", "Sailing", "Snorkeling"]),
    ("winter_sports", "Winter Sports", "sports", "winter_sports", "easy", ["Skiing", "Snowboard", "Ice Skating", "Sledding", "Hockey", "Curling"]),
    ("racket_games", "Racket Sports", "sports", "racket_sports", "medium", ["Tennis", "Badminton", "Squash", "Ping Pong", "Pickleball", "Racquetball"]),
    ("track_events", "Track & Field", "sports", "track", "medium", ["Sprint", "Marathon", "Hurdles", "Relay", "High Jump", "Long Jump", "Javelin"]),
    ("gym_workout", "Exercise", "sports", "fitness", "easy", ["Running", "Jogging", "Cycling", "Pushup", "Yoga", "Stretching", "Jumping"]),
    ("gym_gear", "Gym Equipment", "sports", "gym_gear", "medium", ["Dumbbell", "Treadmill", "Yoga Mat", "Jump Rope", "Barbell", "Kettlebell"]),
    ("soccer_game", "Soccer", "sports", "soccer", "easy", ["Goal", "Kick", "Cleats", "Referee", "Goalkeeper", "Penalty", "Pass"]),
    ("baseball_game", "Baseball", "sports", "baseball", "easy", ["Bat", "Home Run", "Pitcher", "Catcher", "Glove", "Helmet", "Inning"]),
    ("basketball_game", "Basketball", "sports", "basketball", "easy", ["Hoop", "Dribble", "Dunk", "Court", "Rebound", "Jersey", "Referee"]),
    ("bowling_alley", "Bowling", "sports", "bowling", "easy", ["Bowling Ball", "Pins", "Strike", "Spare", "Lane", "Alley"]),
    ("golf_course", "Golf", "sports", "golf", "medium", ["Club", "Tee", "Hole", "Green", "Caddy", "Putter", "Birdie"]),
    ("cycling_sport", "Cycling", "sports", "cycling", "easy", ["Bike", "Helmet", "Pedal", "Chain", "Handlebar", "Tire", "Trail"]),
    ("swimming_pool", "Swimming Pool", "sports", "pool", "easy", ["Pool", "Swimsuit", "Goggles", "Floatie", "Lifeguard", "Towel", "Dive"]),
    ("playground_fun", "Playground", "sports", "playground", "easy", ["Slide", "Swing", "Seesaw", "Sandbox", "Monkey Bars", "Tag"]),
    ("board_games", "Board Games", "sports", "board_games", "easy", ["Chess", "Checkers", "Dice", "Domino", "Scrabble", "Monopoly"]),
    ("chess_set", "Chess Pieces", "sports", "chess", "easy", ["King", "Queen", "Knight", "Bishop", "Rook", "Pawn"]),
    ("card_suits", "Playing Cards", "sports", "cards", "easy", ["Hearts", "Spades", "Clubs", "Diamonds", "Ace", "Joker", "Deck"]),
    ("kids_toys", "Toys", "sports", "toys", "easy", ["Doll", "Kite", "Puzzle", "Teddy Bear", "Yo-Yo", "Marble", "Lego", "Train Set"]),
    ("video_games", "Video Games", "sports", "videogames", "easy", ["Controller", "Joystick", "Console", "Level", "Score", "Player", "Avatar"]),
    ("arcade_fun", "Arcade", "sports", "arcade", "easy", ["Pinball", "Claw Game", "Token", "High Score", "Air Hockey", "Tickets"]),
    ("circus_show", "Circus", "sports", "circus", "easy", ["Clown", "Acrobat", "Juggler", "Trapeze", "Big Top", "Tightrope", "Lion Tamer"]),
    ("theme_park", "Theme Park", "sports", "theme_park", "easy", ["Coaster", "Ferris Wheel", "Carousel", "Cotton Candy", "Bumper Car", "Ticket", "Midway"]),
    ("camping_trip", "Camping", "sports", "camping", "easy", ["Tent", "Campfire", "Sleeping Bag", "Lantern", "Compass", "Trail", "Backpack"]),
    ("fishing_trip", "Fishing", "sports", "fishing", "easy", ["Fishing Rod", "Hook", "Bait", "Net", "Bobber", "Tackle", "Boat"]),
    ("hiking_trail", "Hiking", "sports", "hiking", "easy", ["Trail", "Hiking Boot", "Canteen", "Compass", "Backpack", "Map", "Summit"]),

    # --- VEHICLES, ROADS & TRAVEL (travel) ---
    ("transport_all", "Transport", "travel", "vehicles", "easy", ["Car", "Bus", "Train", "Bicycle", "Airplane", "Boat", "Truck", "Subway"]),
    ("boats_ships", "Boats & Ships", "travel", "boats", "easy", ["Ship", "Boat", "Yacht", "Canoe", "Kayak", "Ferry", "Sailboat", "Submarine"]),
    ("air_vehicles", "Air Travel", "travel", "air", "easy", ["Airplane", "Jet", "Helicopter", "Hot Balloon", "Glider", "Rocket"]),
    ("rescue_rides", "Rescue Rides", "travel", "rescue", "easy", ["Ambulance", "Fire Truck", "Police Car", "Tow Truck", "Lifeboat"]),
    ("work_trucks", "Big Trucks", "travel", "heavy_veh", "medium", ["Bulldozer", "Excavator", "Tractor", "Dump Truck", "Forklift", "Cement Mix"]),
    ("car_parts", "Car Parts", "travel", "car_parts", "easy", ["Wheel", "Tire", "Engine", "Brake", "Headlight", "Trunk", "Horn", "Seatbelt"]),
    ("gas_station", "Gas Station", "travel", "gas", "easy", ["Gas Pump", "Fuel", "Car Wash", "Air Pump", "Receipt", "Snacks"]),
    ("bike_parts", "Bike Parts", "travel", "bike_parts", "medium", ["Pedal", "Chain", "Handlebar", "Spoke", "Saddle", "Gear", "Kickstand"]),
    ("travel_gear", "Travel Items", "travel", "travel_items", "easy", ["Passport", "Ticket", "Suitcase", "Map", "Luggage", "Boarding Pass", "Visa"]),
    ("at_airport", "Airport", "travel", "airport", "medium", ["Runway", "Gate", "Terminal", "Luggage", "Pilot", "Customs", "Security"]),
    ("at_station", "Train Travel", "travel", "trains", "medium", ["Station", "Platform", "Tracks", "Ticket", "Conductor", "Locomotive", "Caboose"]),
    ("hotel_stay", "Hotel Stay", "travel", "hotel", "easy", ["Lobby", "Key Card", "Elevator", "Room Service", "Suitcase", "Towel", "Checkout"]),
    ("roads_streets", "Roads", "travel", "roads", "easy", ["Street", "Highway", "Bridge", "Tunnel", "Crosswalk", "Sidewalk", "Alley"]),
    ("road_signs", "Traffic Signs", "travel", "signs", "easy", ["Stop Sign", "Traffic Light", "Crosswalk", "Speed Limit", "Yield", "One Way"]),

    # --- PLACES & WORLD GEOGRAPHY (world) ---
    ("town_places", "Town Places", "world", "places", "easy", ["Park", "Hospital", "School", "Bank", "Library", "Museum", "Hotel", "Bakery"]),
    ("stores_shops", "Shops", "world", "shops", "easy", ["Grocery", "Mall", "Bookstore", "Pharmacy", "Market", "Toy Store", "Cafe", "Pet Shop"]),
    ("school_places", "School Areas", "world", "school_area", "easy", ["Library", "Cafeteria", "Gym", "Playground", "Office", "Art Room", "Hallway"]),
    ("farm_places", "On the Farm", "world", "farm_place", "easy", ["Barn", "Pasture", "Chicken Coop", "Tractor", "Orchard", "Pond", "Silo", "Fence"]),
    ("restaurant_visit", "Restaurant", "world", "restaurant", "easy", ["Menu", "Waiter", "Table", "Chef", "Bill", "Tip", "Dessert", "Drink"]),
    ("zoo_visit", "At the Zoo", "world", "zoo_place", "easy", ["Cage", "Aquarium", "Zookeeper", "Map", "Popcorn", "Gift Shop", "Exhibit"]),
    ("continents_list", "Continents", "world", "continents", "easy", ["Africa", "Asia", "Europe", "Australia", "Antarctica", "South America"]),
    ("countries_popular", "Countries", "world", "countries", "easy", ["India", "Japan", "France", "Brazil", "Canada", "Italy", "Egypt", "Spain"]),
    ("more_countries", "World Nations", "world", "countries", "medium", ["Germany", "Mexico", "Australia", "Greece", "Thailand", "Norway", "Kenya"]),
    ("world_cities", "Famous Cities", "world", "cities", "medium", ["London", "Paris", "Tokyo", "New York", "Rome", "Sydney", "Cairo", "Dubai"]),
    ("us_cities", "Big Cities", "world", "cities", "medium", ["Chicago", "Miami", "Seattle", "Boston", "Houston", "Los Angeles"]),
    ("world_oceans", "Oceans", "world", "oceans_geo", "easy", ["Pacific", "Atlantic", "Indian", "Arctic", "Southern"]),
    ("famous_rivers", "Great Rivers", "world", "rivers_geo", "medium", ["Nile", "Amazon", "Thames", "Ganges", "Mississippi", "Danube"]),
    ("landmarks", "Landmarks", "world", "landmarks", "medium", ["Eiffel Tower", "Pyramids", "Taj Mahal", "Big Ben", "Colosseum", "Great Wall"]),
    ("world_languages", "Languages", "world", "languages", "easy", ["English", "Spanish", "French", "Hindi", "Japanese", "Arabic", "Chinese"]),

    # --- TECH, COMPUTERS & DEVICES (tech) ---
    ("tech_devices", "Technology", "tech", "tech_dev", "easy", ["Phone", "Laptop", "Tablet", "Computer", "Screen", "Printer", "Camera", "TV"]),
    ("computer_parts", "Computer Gear", "tech", "comp_parts", "easy", ["Keyboard", "Monitor", "Mouse", "Webcam", "Speaker", "Charger", "USB"]),
    ("internet_terms", "Internet", "tech", "internet", "medium", ["Website", "Browser", "Email", "Wi-Fi", "Download", "Search", "Link", "Upload"]),
    ("phone_apps", "Phone Apps", "tech", "phone_apps", "easy", ["Camera", "Clock", "Alarm", "Message", "Call", "Maps", "Weather", "Notes"]),
    ("smart_home", "Smart Home", "tech", "smart_home", "medium", ["Speaker", "Doorbell", "Thermostat", "Sensor", "Voice App", "Wi-Fi Plug"]),
    ("office_machines", "Machines", "tech", "machines", "easy", ["Printer", "Scanner", "Shredder", "Calculator", "Copy Machine", "Fan"]),

    # --- TOOLS & WORKSHOP (tools) ---
    ("tools_workshop", "Tools", "tools", "tools", "easy", ["Hammer", "Wrench", "Pliers", "Saw", "Screwdriver", "Drill", "Nail", "Screw"]),
    ("garden_shed", "Garden Tools", "tools", "garden_tools", "easy", ["Shovel", "Rake", "Hoe", "Trowel", "Watering Can", "Wheelbarrow", "Gloves"]),
    ("painting_home", "House Paint", "tools", "house_paint", "easy", ["Paintbrush", "Roller", "Bucket", "Drop Cloth", "Ladder", "Primer", "Tape"]),
    ("carpentry_wood", "Woodshop", "tools", "woodshop", "medium", ["Chisel", "Sandpaper", "Sawdust", "Clamp", "Level", "Workbench", "Mallet"]),
    ("safety_gear", "Safety Gear", "tools", "safety", "easy", ["Hard Hat", "Goggles", "Earplugs", "Gloves", "Reflector", "Mask", "Boots"]),
    ("fire_safety", "Fire Safety", "tools", "fire_safety", "easy", ["Fire Truck", "Hose", "Hydrant", "Siren", "Ladder", "Helmet", "Alarm"]),

    # --- SHOPPING, MONEY & POST (shopping) ---
    ("shopping_store", "Shopping", "shopping", "shopping", "easy", ["Cart", "Cash", "Bag", "Receipt", "Price Tag", "Coupon", "Checkout", "Wallet"]),
    ("money_coins", "Money", "shopping", "money", "easy", ["Coin", "Dollar", "Penny", "Nickel", "Dime", "Quarter", "Bill", "Change"]),
    ("banking_terms", "At the Bank", "shopping", "banking", "medium", ["Account", "Savings", "Deposit", "ATM", "Check", "Vault", "Loan", "Teller"]),
    ("gift_wrapping", "Gifts", "shopping", "gifts", "easy", ["Present", "Ribbon", "Bow", "Gift Wrap", "Card", "Box", "Gift Tag", "Surprise"]),
    ("grocery_aisles", "Grocery Cart", "shopping", "grocery", "easy", ["Bread", "Milk", "Eggs", "Apples", "Soap", "Cereal", "Bag"]),

    # --- TIME, CALENDAR & HOLIDAYS (time) ---
    ("weekdays_days", "Weekdays", "time", "weekdays", "easy", ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]),
    ("months_first", "Early Months", "time", "months", "easy", ["January", "February", "March", "April", "May", "June"]),
    ("months_second", "Later Months", "time", "months", "easy", ["July", "August", "September", "October", "November", "December"]),
    ("times_of_day", "Times of Day", "time", "daytimes", "easy", ["Morning", "Noon", "Afternoon", "Evening", "Night", "Midnight", "Dawn", "Dusk"]),
    ("time_units", "Time Units", "time", "time_units", "easy", ["Second", "Minute", "Hour", "Day", "Week", "Month", "Year", "Decade"]),
    ("holidays_list", "Holidays", "time", "holidays", "easy", ["Christmas", "Halloween", "Easter", "New Year", "Thanksgiving", "Valentine"]),
    ("birthday_fun", "Birthday", "time", "birthday", "easy", ["Cake", "Candles", "Balloon", "Present", "Card", "Party Hat", "Confetti", "Wish"]),
    ("christmas_eve", "Christmas", "time", "christmas", "easy", ["Santa", "Tree", "Gift", "Snowman", "Stocking", "Reindeer", "Sleigh", "Wreath"]),
    ("halloween_night", "Halloween", "time", "halloween", "easy", ["Pumpkin", "Ghost", "Witch", "Candy", "Spider", "Vampire", "Skeleton", "Costume"]),
    ("easter_spring", "Easter", "time", "easter", "easy", ["Bunny", "Easter Egg", "Basket", "Chick", "Spring", "Chocolate", "Hunt"]),
    ("wedding_celebration", "Wedding", "time", "wedding", "easy", ["Bride", "Groom", "Ring", "Cake", "Flowers", "Veil", "Bouquet", "Music"]),

    # --- STORIES, MAGIC & HEROES (fantasy) ---
    ("castle_kingdom", "Castle Life", "fantasy", "castle", "easy", ["Castle", "King", "Queen", "Knight", "Dragon", "Crown", "Throne", "Moat"]),
    ("pirates_sea", "Pirates", "fantasy", "pirates", "easy", ["Pirate", "Ship", "Treasure", "Map", "Parrot", "Anchor", "Gold", "Compass"]),
    ("magic_fairytale", "Fairytale", "fantasy", "fairytale", "easy", ["Wizard", "Fairy", "Unicorn", "Wand", "Magic", "Potion", "Elf", "Giant"]),
    ("superheroes", "Superheroes", "fantasy", "heroes", "easy", ["Cape", "Mask", "Shield", "Hero", "Rescue", "Sidekick", "Flight"]),
    ("greek_myths", "Myths", "fantasy", "myths", "medium", ["Phoenix", "Griffin", "Pegasus", "Dragon", "Mermaid", "Centaur"]),
    ("detective_clues", "Mystery", "fantasy", "mystery", "easy", ["Clue", "Magnifier", "Footprint", "Suspect", "Secret", "Detective", "Alibi"]),

    # --- ACTIONS, OPPOSITES & CONCEPTS (concepts) ---
    ("actions_verbs", "Actions", "concepts", "actions", "easy", ["Walk", "Run", "Jump", "Swim", "Climb", "Dance", "Sing", "Skip"]),
    ("cooking_actions", "Cooking Verbs", "concepts", "cook_verbs", "easy", ["Bake", "Boil", "Fry", "Chop", "Mix", "Stir", "Slice", "Grill"]),
    ("morning_steps", "Morning Steps", "concepts", "routine_am", "easy", ["Wake Up", "Stretch", "Shower", "Brush", "Breakfast", "Get Dressed"]),
    ("school_actions", "Study Verbs", "concepts", "study_verbs", "easy", ["Read", "Write", "Draw", "Learn", "Count", "Spell", "Listen", "Ask"]),
    ("sports_verbs", "Move Verbs", "concepts", "move_verbs", "easy", ["Throw", "Catch", "Kick", "Hit", "Bounce", "Pass", "Score", "Cheer"]),
    ("sizes_words", "Sizes", "concepts", "sizes", "easy", ["Tiny", "Small", "Medium", "Large", "Huge", "Giant", "Little", "Big"]),
    ("temperature_words", "Temperatures", "concepts", "temps", "easy", ["Freezing", "Cold", "Cool", "Warm", "Hot", "Boiling", "Chilly", "Icy"]),
    ("speed_words", "Speeds", "concepts", "speeds", "easy", ["Fast", "Slow", "Quick", "Rapid", "Swift", "Steady"]),
    ("sounds_noises", "Noises", "concepts", "sounds", "easy", ["Bang", "Crash", "Whisper", "Splash", "Buzz", "Pop", "Ring", "Click"]),
    ("light_words", "Bright Words", "concepts", "light", "easy", ["Glow", "Sparkle", "Shine", "Flash", "Beam", "Twinkle", "Bright"]),
    ("number_words", "Number Words", "concepts", "numbers", "easy", ["Zero", "One", "Two", "Three", "Four", "Five", "Ten", "Hundred"]),
]
