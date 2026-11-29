import json
from datetime import datetime, timedelta
from sqlalchemy.orm import Session

from app.core.security import hash_password
from app.db.models import (
    Address,
    CartItem,
    Category,
    Favorite,
    Order,
    OrderItem,
    Product,
    Review,
    User,
)

CATEGORIES_DATA = [
    {"id": "digital", "name": "数码家电", "emoji": "📱", "bg_theme": "lilac", "slogan": "旗舰新品首发，官方正品联保", "sort_order": 1},
    {"id": "fashion", "name": "服饰穿搭", "emoji": "🧥", "bg_theme": "peach", "slogan": "轻暖质感剪裁，四季百搭衣橱", "sort_order": 2},
    {"id": "home", "name": "居家生活", "emoji": "🛋️", "bg_theme": "mint", "slogan": "提升居家幸福感的实用好物", "sort_order": 3},
    {"id": "beauty", "name": "美妆个护", "emoji": "🧴", "bg_theme": "peach", "slogan": "温和科学护肤，日常精致护理", "sort_order": 4},
    {"id": "food", "name": "零食生鲜", "emoji": "🍓", "bg_theme": "lime", "slogan": "精选产地风味，日常鲜食补给", "sort_order": 5},
    {"id": "sports", "name": "运动户外", "emoji": "🏕️", "bg_theme": "mint", "slogan": "轻装出发，解锁城市与山野", "sort_order": 6},
    {"id": "phone", "name": "手机", "emoji": "📲", "bg_theme": "lilac", "slogan": "旗舰手机与多规格选购", "sort_order": 7},
]

PRODUCTS_DATA = [
    {"id": 1, "cat_id": "phone", "name": "Mate 80 Pro 旗舰手机", "sub": "超聚光影像 · 鸿蒙原生流畅体验", "price": 5999, "orig_price": 6499, "emoji": "📱", "bg_theme": "lilac", "tags": ["新品首发", "官方质保"], "sold_count": 23400, "origin": "深圳", "is_deal": True, "specs": [{"label": "12GB+256GB", "price": 5999, "origPrice": 6499}, {"label": "12GB+512GB", "price": 6699, "origPrice": 7199}, {"label": "16GB+1TB", "price": 7699, "origPrice": 8299}]},
    {"id": 2, "cat_id": "digital", "name": "FreeBuds Pro 降噪耳机", "sub": "智慧动态降噪 · 空间音频", "price": 1199, "orig_price": 1399, "emoji": "🎧", "bg_theme": "lilac", "tags": ["爆款热卖"], "sold_count": 18200, "origin": "东莞", "is_deal": True, "specs": [{"label": "标准版", "price": 1199, "origPrice": 1399}, {"label": "无线充版", "price": 1299, "origPrice": 1499}, {"label": "礼盒套装", "price": 1399, "origPrice": 1599}]},
    {"id": 3, "cat_id": "digital", "name": "星选客制化机械键盘", "sub": "三模无线 · Gasket 软弹手感", "price": 399, "orig_price": 499, "emoji": "⌨️", "bg_theme": "mint", "tags": ["三模热插拔"], "sold_count": 9600, "origin": "苏州", "is_deal": False, "specs": [{"label": "87键茶轴", "price": 399, "origPrice": 499}, {"label": "87键静音轴", "price": 429, "origPrice": 529}, {"label": "104键全尺寸", "price": 479, "origPrice": 579}]},
    {"id": 4, "cat_id": "digital", "name": "Watch GT 智能运动手表", "sub": "两周长续航 · 血氧心率监测", "price": 1488, "orig_price": 1688, "emoji": "⌚", "bg_theme": "milk", "tags": ["长续航"], "sold_count": 12100, "origin": "深圳", "is_deal": False, "specs": [{"label": "46mm曜石黑", "price": 1488, "origPrice": 1688}, {"label": "41mm流光金", "price": 1488, "origPrice": 1688}, {"label": "钛金属款", "price": 2188, "origPrice": 2388}]},

    {"id": 5, "cat_id": "fashion", "name": "防泼水轻量机能风衣", "sub": "三防科技面料 · 通勤防风防雨", "price": 329, "orig_price": 459, "emoji": "🧥", "bg_theme": "peach", "tags": ["人气TOP", "轻薄"], "sold_count": 15400, "origin": "杭州", "is_deal": True, "specs": [{"label": "M 雾霾蓝", "price": 329, "origPrice": 459}, {"label": "L 曜石黑", "price": 329, "origPrice": 459}, {"label": "XL 燕麦灰", "price": 329, "origPrice": 459}]},
    {"id": 6, "cat_id": "fashion", "name": "重磅新疆长绒棉卫衣", "sub": "420g 高克重 · 不起球不变形", "price": 169, "orig_price": 239, "emoji": "👕", "bg_theme": "lime", "tags": ["纯棉透气"], "sold_count": 31200, "origin": "宁波", "is_deal": False, "specs": [{"label": "M 奶白色", "price": 169, "origPrice": 239}, {"label": "L 炭灰色", "price": 169, "origPrice": 239}, {"label": "XL 浅丁香", "price": 179, "origPrice": 249}]},
    {"id": 7, "cat_id": "fashion", "name": "复古厚底慢跑休闲鞋", "sub": "回弹中底 · 显高百搭不累脚", "price": 389, "orig_price": 529, "emoji": "👟", "bg_theme": "peach", "tags": ["明星同款"], "sold_count": 8800, "origin": "晋江", "is_deal": False, "specs": [{"label": "39码", "price": 389, "origPrice": 529}, {"label": "41码", "price": 389, "origPrice": 529}, {"label": "42码", "price": 389, "origPrice": 529}]},
    {"id": 8, "cat_id": "fashion", "name": "极简通勤植鞣托特包", "sub": "大容量可装 14 寸电脑", "price": 259, "orig_price": 349, "emoji": "👜", "bg_theme": "milk", "tags": ["质感皮料"], "sold_count": 6700, "origin": "广州", "is_deal": False, "specs": [{"label": "经典黑", "price": 259, "origPrice": 349}, {"label": "焦糖棕", "price": 259, "origPrice": 349}, {"label": "大号礼盒", "price": 299, "origPrice": 399}]},

    {"id": 9, "cat_id": "home", "name": "北欧智能护眼台灯", "sub": "国AA级照度 · 无频闪无蓝光", "price": 189, "orig_price": 259, "emoji": "💡", "bg_theme": "milk", "tags": ["护眼认证"], "sold_count": 21000, "origin": "中山", "is_deal": True, "specs": [{"label": "基础款", "price": 189, "origPrice": 259}, {"label": "无线充款", "price": 239, "origPrice": 319}, {"label": "旗舰感应款", "price": 299, "origPrice": 389}]},
    {"id": 10, "cat_id": "home", "name": "慢回弹零压记忆棉枕", "sub": "分区护颈支撑 · 可拆洗枕套", "price": 149, "orig_price": 219, "emoji": "🛏️", "bg_theme": "lilac", "tags": ["助眠好物"], "sold_count": 17500, "origin": "南通", "is_deal": False, "specs": [{"label": "标准护颈款", "price": 149, "origPrice": 219}, {"label": "加宽升级款", "price": 189, "origPrice": 269}, {"label": "双人一对装", "price": 279, "origPrice": 399}]},
    {"id": 11, "cat_id": "home", "name": "极简骨瓷手冲咖啡杯", "sub": "温润透亮 · 礼盒送礼首选", "price": 79, "orig_price": 119, "emoji": "☕", "bg_theme": "mint", "tags": ["高颜值"], "sold_count": 11300, "origin": "景德镇", "is_deal": False, "specs": [{"label": "320ml单杯", "price": 79, "origPrice": 119}, {"label": "一杯一碟", "price": 109, "origPrice": 159}, {"label": "双人礼盒装", "price": 189, "origPrice": 269}]},
    {"id": 12, "cat_id": "home", "name": "可折叠加厚桌面收纳箱", "sub": "磁吸前开门 · 稳固叠放省空间", "price": 49, "orig_price": 69, "emoji": "📦", "bg_theme": "lime", "tags": ["居家必备"], "sold_count": 42000, "origin": "台州", "is_deal": False, "specs": [{"label": "20L单只", "price": 49, "origPrice": 69}, {"label": "35L单只", "price": 65, "origPrice": 89}, {"label": "35L两只装", "price": 119, "origPrice": 169}]},

    {"id": 13, "cat_id": "beauty", "name": "玻尿酸水润修护精华", "sub": "深层补水维稳 · 敏感肌可用", "price": 219, "orig_price": 289, "emoji": "🧴", "bg_theme": "peach", "tags": ["温和修护"], "sold_count": 19400, "origin": "上海", "is_deal": True, "specs": [{"label": "30ml正装", "price": 219, "origPrice": 289}, {"label": "50ml加量装", "price": 299, "origPrice": 399}, {"label": "双瓶囤货装", "price": 399, "origPrice": 559}]},
    {"id": 14, "cat_id": "beauty", "name": "氨基酸温和洁面慕斯", "sub": "一按即出绵密泡沫 · 洗后不紧绷", "price": 69, "orig_price": 95, "emoji": "🫧", "bg_theme": "mint", "tags": ["热销榜"], "sold_count": 36000, "origin": "广州", "is_deal": False, "specs": [{"label": "150ml单瓶", "price": 69, "origPrice": 95}, {"label": "150ml两瓶装", "price": 125, "origPrice": 179}, {"label": "正装+替换装", "price": 109, "origPrice": 155}]},
    {"id": 15, "cat_id": "beauty", "name": "轻薄倍护清透防晒乳", "sub": "SPF50+ PA++++ · 成膜快不搓泥", "price": 128, "orig_price": 168, "emoji": "☀️", "bg_theme": "lime", "tags": ["清爽不油"], "sold_count": 24800, "origin": "上海", "is_deal": False, "specs": [{"label": "50g单支", "price": 128, "origPrice": 168}, {"label": "50g双支装", "price": 229, "origPrice": 318}, {"label": "防晒礼盒装", "price": 259, "origPrice": 359}]},
    {"id": 16, "cat_id": "beauty", "name": "雪松香氛护手霜礼盒", "sub": "滋润不粘腻 · 留香一整天", "price": 88, "orig_price": 128, "emoji": "💐", "bg_theme": "lilac", "tags": ["伴手礼"], "sold_count": 14200, "origin": "杭州", "is_deal": False, "specs": [{"label": "30g×3支装", "price": 88, "origPrice": 128}, {"label": "30g×5支装", "price": 138, "origPrice": 198}, {"label": "尊享礼盒装", "price": 168, "origPrice": 238}]},

    {"id": 17, "cat_id": "food", "name": "丹东 99 红颜草莓", "sub": "果大香甜 · 产地顺丰直发", "price": 39.9, "orig_price": 49.9, "emoji": "🍓", "bg_theme": "peach", "tags": ["当季鲜果"], "sold_count": 28900, "origin": "丹东", "is_deal": False, "specs": [{"label": "500g精选装", "price": 39.9, "origPrice": 49.9}, {"label": "1kg礼盒装", "price": 75, "origPrice": 95}, {"label": "2kg分享装", "price": 139, "origPrice": 179}]},
    {"id": 18, "cat_id": "food", "name": "现烤法式黄油可颂", "sub": "动物黄油起酥 · 早餐香脆搭档", "price": 26.9, "orig_price": 36, "emoji": "🥐", "bg_theme": "lime", "tags": ["每日现烤"], "sold_count": 19700, "origin": "上海", "is_deal": False, "specs": [{"label": "4枚装", "price": 26.9, "origPrice": 36}, {"label": "8枚装", "price": 49.9, "origPrice": 68}, {"label": "12枚分享装", "price": 69, "origPrice": 96}]},
    {"id": 19, "cat_id": "food", "name": "冷萃黑咖啡浓缩液", "sub": "0糖0脂 · 3秒还原冰美式", "price": 59, "orig_price": 79, "emoji": "🥤", "bg_theme": "milk", "tags": ["办公提神"], "sold_count": 33100, "origin": "杭州", "is_deal": False, "specs": [{"label": "12颗装", "price": 59, "origPrice": 79}, {"label": "24颗装", "price": 109, "origPrice": 149}, {"label": "36颗办公装", "price": 155, "origPrice": 219}]},
    {"id": 20, "cat_id": "food", "name": "每日坚果混合果仁盒", "sub": "6种果仁果干科学配比", "price": 78, "orig_price": 108, "emoji": "🥜", "bg_theme": "milk", "tags": ["营养均衡"], "sold_count": 26400, "origin": "合肥", "is_deal": False, "specs": [{"label": "15袋装", "price": 78, "origPrice": 108}, {"label": "30袋月享装", "price": 145, "origPrice": 198}, {"label": "60袋家庭装", "price": 269, "origPrice": 369}]},

    {"id": 21, "cat_id": "sports", "name": "TPE 防滑加厚瑜伽垫", "sub": "双面防滑纹 · 高弹缓震不塌陷", "price": 99, "orig_price": 139, "emoji": "🧘", "bg_theme": "mint", "tags": ["居家健身"], "sold_count": 16500, "origin": "金华", "is_deal": False, "specs": [{"label": "6mm基础款", "price": 99, "origPrice": 139}, {"label": "8mm加厚款", "price": 119, "origPrice": 169}, {"label": "10mm加宽款", "price": 139, "origPrice": 199}]},
    {"id": 22, "cat_id": "sports", "name": "便携深层放松筋膜枪", "sub": "高频低噪 · 运动后快速排酸", "price": 299, "orig_price": 399, "emoji": "⚡", "bg_theme": "lilac", "tags": ["高颜值便携"], "sold_count": 11200, "origin": "深圳", "is_deal": True, "specs": [{"label": "标准4头版", "price": 299, "origPrice": 399}, {"label": "Pro 6头版", "price": 379, "origPrice": 499}, {"label": "旗舰礼盒装", "price": 429, "origPrice": 559}]},
    {"id": 23, "cat_id": "sports", "name": "轻量防风折叠露营灯", "sub": "三档暖光调色 · 应急充电宝", "price": 118, "orig_price": 158, "emoji": "⛺", "bg_theme": "lime", "tags": ["户外氛围"], "sold_count": 7400, "origin": "宁波", "is_deal": False, "specs": [{"label": "标准续航版", "price": 118, "origPrice": 158}, {"label": "太阳能长续航", "price": 148, "origPrice": 198}, {"label": "双灯套装", "price": 219, "origPrice": 299}]},
    {"id": 24, "cat_id": "sports", "name": "316不锈钢运动保温杯", "sub": "24h保冷保温 · 一键弹盖直饮", "price": 89, "orig_price": 119, "emoji": "🫗", "bg_theme": "mint", "tags": ["食品级316"], "sold_count": 22100, "origin": "永康", "is_deal": False, "specs": [{"label": "600ml日常款", "price": 89, "origPrice": 119}, {"label": "850ml运动款", "price": 109, "origPrice": 145}, {"label": "1000ml户外款", "price": 129, "origPrice": 169}]},
]


def seed_database(db: Session) -> None:
    """Idempotently populate initial catalog, demo user, sample orders, and reviews."""
    for c in CATEGORIES_DATA:
        if not db.query(Category).filter(Category.id == c["id"]).first():
            db.add(Category(**c))
    db.flush()

    for p in PRODUCTS_DATA:
        product = db.get(Product, p["id"])
        if product is None:
            db.add(
                Product(
                    id=p["id"],
                    cat_id=p["cat_id"],
                    name=p["name"],
                    sub=p["sub"],
                    price=p["price"],
                    orig_price=p["orig_price"],
                    specs_json=json.dumps(p["specs"], ensure_ascii=False),
                    emoji=p["emoji"],
                    bg_theme=p["bg_theme"],
                    tags_json=json.dumps(p["tags"], ensure_ascii=False),
                    origin=p["origin"],
                    sold_count=p["sold_count"],
                    stock=999,
                    is_deal=p["is_deal"],
                )
            )
        elif p["cat_id"] == "phone" and product.cat_id == "digital":
            # Move existing phones in place so order, favorite, and review links stay valid.
            product.cat_id = p["cat_id"]
    db.flush()

    demo_user = db.query(User).filter(User.username == "demo").first()
    if not demo_user:
        demo_user = User(
            username="demo",
            password_hash=hash_password("123456"),
            nickname="星选体验官",
            balance=8888.0,
            points=1280,
            user_auth_enabled=True,
        )
        db.add(demo_user)
        db.flush()

        addr_home = Address(
            user_id=demo_user.id,
            name="林小桃",
            phone="138****6021",
            area="上海市静安区",
            detail="梧桐里 3 号 2 单元 602",
            tag="家",
            short_name="梧桐里 3 号",
            is_default=True,
        )
        addr_work = Address(
            user_id=demo_user.id,
            name="林小桃",
            phone="138****6021",
            area="上海市徐汇区",
            detail="漕溪北路 88 号 15F",
            tag="公司",
            short_name="漕溪北路88号",
            is_default=False,
        )
        db.add_all([addr_home, addr_work])

        db.add_all([
            CartItem(user_id=demo_user.id, product_id=2, spec_index=0, qty=1, checked=True),
            CartItem(user_id=demo_user.id, product_id=9, spec_index=0, qty=1, checked=True),
        ])
        db.add_all([
            Favorite(user_id=demo_user.id, product_id=1),
            Favorite(user_id=demo_user.id, product_id=5),
            Favorite(user_id=demo_user.id, product_id=13),
        ])

        addr_snap = json.dumps(
            {
                "name": addr_home.name,
                "phone": addr_home.phone,
                "area": addr_home.area,
                "detail": addr_home.detail,
                "tag": addr_home.tag,
            },
            ensure_ascii=False,
        )
        now = datetime(2026, 11, 28, 9, 30)

        o1 = Order(
            order_no="SM202611280930",
            user_id=demo_user.id,
            status="delivering",
            total_amt=478.0,
            pay_method="wx",
            delivery_slot="今天 极速发出",
            addr_snapshot=addr_snap,
            remark="放驿站代收即可",
            created_at=now,
        )
        o2 = Order(
            order_no="SM202611271905",
            user_id=demo_user.id,
            status="unpaid",
            total_amt=329.0,
            pay_method="wx",
            delivery_slot="明天 09:00-12:00",
            addr_snapshot=addr_snap,
            remark="",
            created_at=now - timedelta(days=1),
        )
        o3 = Order(
            order_no="SM202611251420",
            user_id=demo_user.id,
            status="done",
            total_amt=108.9,
            pay_method="bal",
            delivery_slot="11-25 18:00-20:00",
            addr_snapshot=addr_snap,
            remark="",
            created_at=now - timedelta(days=3),
        )
        db.add_all([o1, o2, o3])
        db.flush()

        db.add_all([
            OrderItem(
                order_no=o1.order_no, product_id=3, product_name="星选客制化机械键盘",
                product_emoji="⌨️", bg_theme="mint", spec_index=0, spec_label="87键茶轴", unit_price=399.0, qty=1
            ),
            OrderItem(
                order_no=o1.order_no, product_id=11, product_name="极简骨瓷手冲咖啡杯",
                product_emoji="☕", bg_theme="mint", spec_index=0, spec_label="320ml单杯", unit_price=79.0, qty=1
            ),
            OrderItem(
                order_no=o2.order_no, product_id=5, product_name="防泼水轻量机能风衣",
                product_emoji="🧥", bg_theme="peach", spec_index=0, spec_label="M 雾霾蓝", unit_price=329.0, qty=1
            ),
            OrderItem(
                order_no=o3.order_no, product_id=14, product_name="氨基酸温和洁面慕斯",
                product_emoji="🫧", bg_theme="mint", spec_index=0, spec_label="150ml单瓶", unit_price=69.0, qty=1
            ),
            OrderItem(
                order_no=o3.order_no, product_id=17, product_name="丹东 99 红颜草莓",
                product_emoji="🍓", bg_theme="peach", spec_index=0, spec_label="500g精选装", unit_price=39.9, qty=1
            ),
        ])

        db.add_all([
            Review(
                user_id=demo_user.id,
                product_id=14,
                order_no=o3.order_no,
                rating=5,
                content="泡沫很细腻，洗完脸一点都不紧绷，已经回购第二次了。",
                created_at=now - timedelta(days=2),
            ),
        ])

    seed_reviewer = db.query(User).filter(User.username == "reviewer_seed").first()
    if not seed_reviewer:
        seed_reviewer = User(
            username="reviewer_seed",
            password_hash=hash_password("seed_unused_123456"),
            nickname="张***轩",
            balance=0.0,
            points=0,
            user_auth_enabled=False,
        )
        db.add(seed_reviewer)
        db.flush()
        seed_order = Order(
            order_no="SM_SEED_001",
            user_id=seed_reviewer.id,
            status="done",
            total_amt=6398.0,
            pay_method="wx",
            delivery_slot="已完成",
            addr_snapshot="{}",
            remark="",
        )
        db.add(seed_order)
        db.flush()
        db.add_all([
            Review(
                user_id=seed_reviewer.id,
                product_id=1,
                order_no=seed_order.order_no,
                rating=5,
                content="鸿蒙系统丝滑流畅，拍照质感一流，官方直发包装非常严实。",
            ),
            Review(
                user_id=seed_reviewer.id,
                product_id=3,
                order_no=seed_order.order_no,
                rating=5,
                content="Gasket 手感很舒服，无线三模切设备特别快。",
            ),
        ])

    db.commit()
