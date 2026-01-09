import os
import json
import random
import asyncio
import datetime
import time
from typing import Dict, List, Tuple, Optional
from telegram import Update, InlineKeyboardButton, InlineKeyboardMarkup
from telegram.ext import Application, CommandHandler, CallbackQueryHandler, ContextTypes, MessageHandler, filters
from telegram.constants import ParseMode
import re
from database import db
# 袙 薪邪褔邪谢械 褎邪泄谢邪, 锌芯褋谢械 懈屑锌芯褉褌芯胁:
BOT_SETTINGS = {
    'bot_username': '@胁邪褕_斜芯褌',
    'admin_id': 123456789,  # ID 邪写屑懈薪懈褋褌褉邪褌芯褉邪
    'min_bet': 10,
    'max_bet': 1000000,
    'games_enabled': True
}
# 袣芯薪褎懈谐褍褉邪褑懈褟
BOT_TOKEN = "7567307567:AAHNkw_4gmm90K74W7InOF_GL75bDqfsRk4"
ADMIN_PASSWORD = "374628"
ADMIN_IDS = []
BONUS_AMOUNT = (50, 5000)
INITIAL_BALANCE = 5000
INITIAL_BITCOIN = 0
DUEL_TIMEOUT = 300  # 5 屑懈薪褍褌 薪邪 锌褉懈薪褟褌懈械 写褍褝谢懈
# 袣芯褝褎褎懈褑懈械薪褌褘 写谢褟 懈谐褉
MINE_MULTIPLIERS = {
    1: [1.05, 1.10, 1.15, 1.21, 1.28, 1.35, 1.43, 1.52, 1.62, 1.73, 1.87, 2.02, 2.20, 2.42, 2.69, 3.03, 3.46, 4.04, 4.85, 6.06],
    2: [1.05, 1.15, 1.26, 1.39, 1.53, 1.69, 1.87, 2.08, 2.32, 2.60, 2.94, 3.35, 3.85, 4.46, 5.23, 6.20, 7.44, 9.04, 11.16, 14.02],
    3: [1.10, 1.26, 1.45, 1.68, 1.96, 2.30, 2.72, 3.24, 3.90, 4.74, 5.82, 7.22, 9.06, 11.49, 14.75, 19.21, 25.32, 33.84, 45.96, 63.43],
    4: [1.15, 1.39, 1.68, 2.05, 2.53, 3.15, 3.97, 5.06, 6.54, 8.55, 11.33, 15.25, 20.83, 28.91, 40.81, 58.67, 86.05, 128.99, 197.85, 310.93],
    5: [1.21, 1.53, 1.96, 2.53, 3.32, 4.43, 6.01, 8.30, 11.66, 16.67, 24.31, 36.13, 54.81, 84.96, 134.78, 219.51, 366.58, 629.85, 1112.43, 2021.69],
    6: [1.28, 1.70, 2.30, 3.17, 4.43, 6.30, 9.13, 13.50, 20.39, 31.48, 49.76, 80.63, 133.86, 228.56, 401.68, 726.04, 1351.03, 2587.48, 5115.08, 10386.45]
}
PYRAMID_MULTIPLIERS = {
    1: [1.0, 1.46, 2.18, 3.27, 4.91, 7.37, 11.05, 16.57, 24.86, 37.29, 55.94, 83.91, 125.87, 188.8, 283.2, 424.8, 637.2],
    2: [1.0, 2.18, 4.91, 11.05, 24.86, 55.94, 125.87, 283.2, 637.2, 1433.7, 3225.8, 7258.0, 16330.5, 36743.6, 82673.1, 186000.0, 418500.0]
}
# 袨斜薪芯胁谢械薪薪褘械 泻芯褝褎褎懈褑懈械薪褌褘 写谢褟 斜邪褕薪懈
TOWER_MULTIPLIERS = {
    1: [1.21, 1.52, 1.89, 2.37, 2.96, 3.70, 4.63, 5.78, 7.23],
    2: [1.62, 2.69, 4.49, 7.48, 12.47, 20.79, 34.65, 57.75, 96.25],
    3: [2.42, 6.06, 15.16, 37.89, 94.73, 236.82, 592.04, 900.0, 1233.0],
    4: [4.85, 24.25, 121.25, 606.25, 3031.25, 3565.0, 4212.0, 5125.0, 6000.0]
}
GOLD_MULTIPLIERS = [2, 4, 8, 16, 32, 64, 128, 256, 512, 1024, 2048, 4096]
BITCOIN_RATE = 500
BITCOIN_RATE_PERCENTAGE = 0

HELPER_RANKS = {
    1: {
        "name": "啸械谢锌械褉 1",
        "color": "馃煝",
        "permissions": ["袩褉芯褋屑芯褌褉 蟹邪褟胁芯泻 薪邪 斜邪薪"]
    },
    2: {
        "name": "啸械谢锌械褉 2", 
        "color": "馃煛",
        "permissions": ["袨写芯斜褉械薪懈械/芯褌泻谢芯薪械薪懈械 斜邪薪芯胁", "袪邪蟹斜邪薪 锌芯谢褜蟹芯胁邪褌械谢械泄"]
    },
    3: {
        "name": "啸械谢锌械褉 3",
        "color": "馃敶",
        "permissions": ["袨写芯斜褉械薪懈械 泻褉械写懈褌芯胁", "小芯蟹写邪薪懈械 锌褉芯屑芯泻芯写芯胁", "袩褉芯褋屑芯褌褉 褋褌邪褌懈褋褌懈泻懈"]
    }
}

# 袛械锌芯蟹懈褌褘
DEPOSIT_RATES = {
    "3_days": {"term": 3, "interest": 2},
    "16_days": {"term": 16, "interest": 15},
    "30_days": {"term": 30, "interest": 25}
}
CREDIT_INTEREST = 10

# 袘懈蟹薪械褋褘
BUSINESSES = {
    "larek": {"name": "袥邪褉褢泻", "price": 2000000, "hourly_profit": 10500, "daily_profit": 255000, "emoji": "馃彧"},
    "shinomontazh": {"name": "楔懈薪芯屑芯薪褌邪卸", "price": 4000000, "hourly_profit": 16800, "daily_profit": 405000, "emoji": "馃敡"},
    "magazine24": {"name": "袦邪谐邪蟹懈薪 24/7", "price": 8000000, "hourly_profit": 25000, "daily_profit": 600000, "emoji": "馃彫"},
    "zapravka": {"name": "袟邪锌褉邪胁泻邪", "price": 15000000, "hourly_profit": 40000, "daily_profit": 960000, "emoji": "鉀�"},
    "avtosalon": {"name": "袗胁褌芯褋邪谢芯薪", "price": 22500000, "hourly_profit": 60000, "daily_profit": 1440000, "emoji": "馃殫"}
}
# 笑械薪邪 褔械泻芯胁芯泄 泻薪懈卸泻懈
CHECKBOOK_PRICE = 100000  # 100,000 VsCoin 蟹邪 褔械泻芯胁褍褞 泻薪懈卸泻褍

# 袦懈薪懈屑邪谢褜薪邪褟 懈 屑邪泻褋懈屑邪谢褜薪邪褟 褋褍屑屑邪 褔械泻邪
MIN_CHECK_AMOUNT = 100  # 袦懈薪懈屑褍屑 100 VsCoin
MAX_CHECK_AMOUNT = 1000000  # 袦邪泻褋懈屑褍屑 1,000,000 VsCoin

# 袦邪泻褋懈屑邪谢褜薪芯械 泻芯谢懈褔械褋褌胁芯 邪泻褌懈胁邪褑懈泄 (芯谐褉邪薪懈褔械薪芯 锌芯 褋褍屑屑械 1,000,000)
MAX_CHECK_ACTIVATIONS = 1000000  # 袦邪泻褋懈屑褍屑 邪泻褌懈胁邪褑懈泄 (芯谐褉邪薪懈褔械薪芯 褋褍屑屑邪褉薪芯泄 褋褍屑屑芯泄)

# 小褉芯泻 写械泄褋褌胁懈褟 褔械泻邪 (写薪械泄)
CHECK_EXPIRY_DAYS = 30  # 效械泻懈 写械泄褋褌胁懈褌械谢褜薪褘 30 写薪械泄
# 袘邪蟹邪 写邪薪薪褘褏


# НОВОЕ (добавьте это):
# ==================== ИМПОРТ БАЗЫ ДАННЫХ ====================
# Импортируем вашу существующую базу данных
from database import db
# ВАЖНО: Убедитесь, что файл database.py находится в той же папке

def format_number(num):
    if num >= 1000000000:
        return f"{num/1000000000:.2f}ккк".replace('.', ',')
    elif num >= 1000000:
        return f"{num/1000000:.2f}M".replace('.', ',')
    elif num >= 1000:
        return f"{num/1000:.1f}K".replace('.', ',')
    return str(num)

def parse_bet(text, user_balance=None):
    text = text.lower().replace(' ', '').replace(',', '.')
    
    if text == '胁褋械' or text == 'all':
        return user_balance if user_balance is not None else 0
    
    if '泻泻' in text:
        num = float(text.replace('泻泻', '')) * 1000000
    elif '泻' in text:
        num = float(text.replace('泻', '')) * 1000
    elif 'b' in text:
        num = float(text.replace('ккк', '')) * 1000000000
    elif 'm' in text:
        num = float(text.replace('m', '')) * 1000000
    elif 'k' in text:
        num = float(text.replace('k', '')) * 1000
    else:
        try:
            num = float(text)
        except ValueError:
            return 0
    
    return int(num)


def require_same_user(func):
    """袛械泻芯褉邪褌芯褉 写谢褟 锌褉芯胁械褉泻懈, 褔褌芯 锌芯谢褜蟹芯胁邪褌械谢褜 胁蟹邪懈屑芯写械泄褋褌胁褍械褌 褋芯 褋胁芯懈屑 泻芯薪褌械薪褌芯屑"""
    @wraps(func)
    async def wrapper(update: Update, context: ContextTypes.DEFAULT_TYPE, *args, **kwargs):
        query = update.callback_query if hasattr(update, 'callback_query') else None
        
        if not query:
            return await func(update, context, *args, **kwargs)
        
        user = query.from_user
        callback_data = query.data
        
        # 袩褉芯胁械褉褟械屑, 褋芯写械褉卸懈褌 谢懈 callback_data user_id
        if '_user_' in callback_data:
            # 袠蟹胁谢械泻邪械屑 user_id 懈蟹 callback_data
            parts = callback_data.split('_user_')
            if len(parts) == 2:
                callback_user_id = int(parts[1].split('_')[0]) if parts[1].split('_')[0].isdigit() else None
                if callback_user_id and callback_user_id != user.id:
                    await query.answer("鉂� 协褌芯 薪械 胁邪褕邪 泻薪芯锌泻邪!", show_alert=True)
                    return
        
        # 袛谢褟 泻薪芯锌芯泻, 泻芯褌芯褉褘械 薪械 褋芯写械褉卸邪褌 user_id, 锌褉芯胁械褉褟械屑 写褉褍谐懈屑懈 褋锌芯褋芯斜邪屑懈
        elif callback_data.startswith('balance_'):
            # 袛谢褟 斜邪谢邪薪褋邪 锌褉芯胁械褉褟械屑, 褔褌芯 锌芯谢褜蟹芯胁邪褌械谢褜 薪械 薪邪卸懈屑邪械褌 褔褍卸褍褞 泻薪芯锌泻褍
            # 袠褖械屑 褋芯芯斜褖械薪懈械, 泻 泻芯褌芯褉芯屑褍 锌褉懈胁褟蟹邪薪邪 泻薪芯锌泻邪
            message_text = query.message.text if query.message else ""
            if f"tg://user?id={user.id}" not in message_text and str(user.id) not in message_text:
                await query.answer("鉂� 协褌芯 薪械 胁邪褕邪 泻薪芯锌泻邪!", show_alert=True)
                return
        
        elif callback_data.startswith('help_'):
            # 袩芯屑芯褖褜 写芯褋褌褍锌薪邪 胁褋械屑
            pass
        
        elif callback_data.startswith(('mines_', 'gold_', 'tower_', 'pyramid_', 'chest_', 
                                     'twentyone_', 'basketball_', 'duel_')):
            # 袛谢褟 懈谐褉 胁 袘袛 锌褉芯胁械褉褟械屑 邪泻褌懈胁薪褍褞 懈谐褉褍
            user_data = db.get_user(user.id)
            game_type_map = {
                'mines': 'mines',
                'gold': 'gold',
                'tower': 'tower',
                'pyramid': 'pyramid',
                'chest': 'chest',
                'twentyone': 'twentyone',
                'basketball': 'basketball',
                'duel': 'duel'
           
            }
            
            for prefix, game_type in game_type_map.items():
                if callback_data.startswith(prefix):
                    if not user_data.get('active_game') or user_data['active_game'].get('type') != game_type:
                        await query.answer("鉂� 协褌芯 薪械 胁邪褕邪 懈谐褉邪 懈谢懈 懈谐褉邪 蟹邪胁械褉褕械薪邪!", show_alert=True)
                        return
                    break
        
        elif callback_data.startswith(('hilo_', 'fb_choice_', 'fb_final_')):
            # 袛谢褟 懈谐褉 胁 context.user_data
            parts = callback_data.split('_')
            if len(parts) > 3:
                game_key = '_'.join(parts[2:])
                if game_key in context.user_data:
                    game_data = context.user_data.get(game_key)
                    if game_data and game_data.get('user_id') != user.id:
                        await query.answer("鉂� 协褌芯 薪械 胁邪褕邪 懈谐褉邪!", show_alert=True)
                        return
        
        elif callback_data.startswith(('earn_', 'check_sub_', 'exchange_', 'biz_', 
                                     'bank_', 'deposit_', 'credit_')):
            # 协褌懈 泻薪芯锌泻懈 写芯谢卸薪褘 斜褘褌褜 蟹邪褖懈褖械薪褘 user_id
            # 袧芯 锌芯泻邪 锌褉芯褋褌芯 褉邪蟹褉械褕邪械屑 (锌芯蟹卸械 写芯斜邪胁懈屑 蟹邪褖懈褌褍)
            pass
        
        elif callback_data.startswith('admin_'):
            # 袗写屑懈薪泻邪 写芯褋褌褍锌薪邪 褌芯谢褜泻芯 邪写屑懈薪邪屑
            user_data = db.get_user(user.id)
            if not user_data.get('is_admin', False):
                await query.answer("鉂� 校 胁邪褋 薪械褌 锌褉邪胁!", show_alert=True)
                return
        
        elif callback_data.startswith('rps_'):
            if callback_data.startswith('rps_choice_'):
                parts = callback_data.split('_')
                if len(parts) > 2:
                    game_id = '_'.join(parts[2:])
                    if hasattr(context.bot_data, 'rps_games') and game_id in context.bot_data.rps_games:
                        game_data = context.bot_data.rps_games[game_id]
                        if user.id not in [game_data['challenger_id'], game_data['opponent_id']]:
                            await query.answer("鉂� 袙褘 薪械 褍褔邪褋褌薪懈泻 褝褌芯泄 懈谐褉褘!", show_alert=True)
                            return
            elif callback_data.startswith(('rps_accept_', 'rps_decline_')):
                parts = callback_data.split('_')
                if len(parts) > 2:
                    challenge_id = parts[2]
                    if hasattr(context.bot_data, 'rps_challenges') and challenge_id in context.bot_data.rps_challenges:
                        challenge = context.bot_data.rps_challenges[challenge_id]
                        if user.id != challenge['opponent_id']:
                            await query.answer("鉂� 协褌芯褌 胁褘蟹芯胁 薪械 写谢褟 胁邪褋!", show_alert=True)
                            return
        
        # 袨斜褖懈械 泻薪芯锌泻懈
        elif callback_data in ['refresh_top', 'game_rules', 'mines_finished', 
                              'duel_finished', 'tower_finished']:
            pass
        
        return await func(update, context, *args, **kwargs)
    return wrapper

async def start(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """袣芯屑邪薪写邪 /start - 薪邪褔邪谢芯 褉邪斜芯褌褘 褋 斜芯褌芯屑"""
    user = update.effective_user
    
    # 袩芯谢褍褔邪械屑 懈谢懈 褋芯蟹写邪械屑 锌芯谢褜蟹芯胁邪褌械谢褟 胁 斜邪蟹械 写邪薪薪褘褏
    user_data = db.get_user(user.id)
    user_data['username'] = user.username or user.full_name
    db.update_user(user.id, user_data)
    
    # 袩褉芯胁械褉褟械屑, 械褋褌褜 谢懈 邪褉谐褍屑械薪褌褘
    if context.args and len(context.args) > 0:
        arg = context.args[0]
        
        # 袩褉芯胁械褉褟械屑, 邪泻褌懈胁懈褉褍械褌褋褟 谢懈 褔械泻 (褎芯褉屑邪褌: check_CHK123 懈谢懈 check_12345)
        if arg.startswith('check_'):
            check_id = arg.replace('check_', '')
            
            # 袩褉芯胁械褉褟械屑 褋褍褖械褋褌胁芯胁邪薪懈械 褔械泻邪
            check_data = None
            
            # 小薪邪褔邪谢邪 锌褉芯斜褍械屑 薪邪泄褌懈 锌芯 薪芯屑械褉褍 (CHK123)
            if check_id.startswith('CHK'):
                check_data = db.get_check_by_number(check_id)
            
            # 袝褋谢懈 薪械 薪邪褕谢懈 锌芯 薪芯屑械褉褍, 锌褉芯斜褍械屑 薪邪泄褌懈 锌芯 ID
            if not check_data:
                check_data = db.get_check(check_id)
            
            if not check_data:
                # 袝褋谢懈 褔械泻 薪械 薪邪泄写械薪
                await update.message.reply_text(
                    f"馃拵 <b>效械泻 薪械 薪邪泄写械薪</b>\n\n"
                    f"鉂� 协褌芯褌 褔械泻 斜褘谢 褍写邪谢械薪, 褍卸械 邪泻褌懈胁懈褉芯胁邪薪 懈谢懈 褋褉芯泻 械谐芯 写械泄褋褌胁懈褟 懈褋褌械泻.",
                    parse_mode=ParseMode.HTML
                )
                return
            
            # 袩褉芯胁械褉褟械屑 褋褌邪褌褍褋
            if check_data['status'] != 'active':
                await update.message.reply_text("鉂� 协褌芯褌 褔械泻 褍卸械 斜褘谢 邪泻褌懈胁懈褉芯胁邪薪 懈谢懈 褍写邪谢械薪")
                return
            
            # 袩褉芯胁械褉褟械屑, 薪械 邪泻褌懈胁懈褉芯胁邪谢 谢懈 褍卸械 锌芯谢褜蟹芯胁邪褌械谢褜
            if user.id in check_data['activated_by']:
                await update.message.reply_text("鈿狅笍 袙褘 褍卸械 邪泻褌懈胁懈褉芯胁邪谢懈 褝褌芯褌 褔械泻")
                return
            
            # 肖芯褉屑懈褉褍械屑 褌械泻褋褌 褔械泻邪
            check_text = f"馃拵 <b>效械泻 薪邪 {format_number(check_data['amount'])} VsCoin</b>\n\n"
            
            # 袛芯斜邪胁谢褟械屑 芯锌懈褋邪薪懈械 褌芯谢褜泻芯 械褋谢懈 芯薪芯 械褋褌褜
            if check_data.get('description'):
                check_text += f"馃挰 {check_data['description']}\n\n"
            
            # 袛芯斜邪胁谢褟械屑 懈薪褎芯褉屑邪褑懈褞 芯斜 邪泻褌懈胁邪褑懈褟褏
            remaining = check_data['total_activations'] - check_data['used_activations']
            check_text += f"馃敇 袨褋褌邪谢芯褋褜 邪泻褌懈胁邪褑懈泄: {remaining}/{check_data['total_activations']}\n\n"
            
            check_text += "袧邪卸屑懈褌械 泻薪芯锌泻褍 薪懈卸械, 褔褌芯斜褘 邪泻褌懈胁懈褉芯胁邪褌褜 褔械泻"
            
            # 小芯蟹写邪械屑 泻薪芯锌泻褍 邪泻褌懈胁邪褑懈懈
            keyboard = [[InlineKeyboardButton("鉁� 袗泻褌懈胁懈褉芯胁邪褌褜", callback_data=f"check_activate_{check_data['id']}")]]
            
            reply_markup = InlineKeyboardMarkup(keyboard)
            
            await update.message.reply_text(
                check_text,
                parse_mode=ParseMode.HTML,
                reply_markup=reply_markup
            )
            return
        
        # 袩褉芯胁械褉褟械屑, 褉械写邪泻褌懈褉褍械褌褋褟 谢懈 褔械泻
        elif arg.startswith('editcheck_'):
            check_id = arg.replace('editcheck_', '')
            
            # 袧邪褏芯写懈屑 褔械泻
            check_data = db.get_check(check_id)
            if not check_data:
                # 袝褋谢懈 薪械 薪邪褕谢懈 锌芯 ID, 锌褉芯斜褍械屑 薪邪泄褌懈 锌芯 薪芯屑械褉褍
                check_data = db.get_check_by_number(check_id)
            
            if check_data:
                if check_data['creator_id'] != user.id:
                    await update.message.reply_text("鉂� 袙褘 薪械 褟胁谢褟械褌械褋褜 褋芯蟹写邪褌械谢械屑 褝褌芯谐芯 褔械泻邪")
                    return
                
                # 袩芯泻邪蟹褘胁邪械屑 屑械薪褞 褉械写邪泻褌懈褉芯胁邪薪懈褟 褋 锌褉邪胁懈谢褜薪芯泄 褋褋褘谢泻芯泄
                check_link = f"https://t.me/qmines_Bot?start=check_{check_data['check_number']}"
                text = (
                    f"鉁忥笍 <b>袪袝袛袗袣孝袠袪袨袙袗孝鞋 效袝袣 #{check_data['check_number']}</b>\n"
                    f"路路路路路路路路路路路路路路路路路路路路路\n"
                    f"馃挵 小褍屑屑邪 蟹邪 邪泻褌懈胁邪褑懈褞: {format_number(check_data['amount'])} Vscoin\n"
                    f"馃敇 袗泻褌懈胁邪褑懈泄: {check_data['used_activations']}/{check_data['total_activations']}\n"
                )
                
                if check_data.get('description'):
                    text += f"馃摑 袨锌懈褋邪薪懈械: {check_data['description']}\n"
                else:
                    text += f"馃摑 袨锌懈褋邪薪懈械: 薪械褌\n"
                
                if check_data.get('password'):
                    text += f"馃攼 袩邪褉芯谢褜: 褍褋褌邪薪芯胁谢械薪\n"
                else:
                    text += f"馃攼 袩邪褉芯谢褜: 薪械褌\n"
                
                text += f"馃敆 小褋褘谢泻邪: <code>{check_link}</code>\n\n"
                text += "袙褘斜械褉懈褌械 写械泄褋褌胁懈械:"
                
                keyboard = [
                    [InlineKeyboardButton("馃摑 袠蟹屑械薪懈褌褜 芯锌懈褋邪薪懈械", callback_data=f"check_setdesc_{check_data['id']}")],
                    [InlineKeyboardButton("馃攼 校褋褌邪薪芯胁懈褌褜/懈蟹屑械薪懈褌褜 锌邪褉芯谢褜", callback_data=f"check_setpass_{check_data['id']}")],
                    [InlineKeyboardButton("馃搵 小泻芯锌懈褉芯胁邪褌褜 褋褋褘谢泻褍", callback_data=f"check_copy_{check_data['id']}")],
                    [InlineKeyboardButton("馃棏 校写邪谢懈褌褜 褔械泻", callback_data=f"check_delete_{check_data['id']}")],
                    [InlineKeyboardButton("馃敊 袙 屑械薪褞", callback_data="check_back")]
                ]
                
                reply_markup = InlineKeyboardMarkup(keyboard)
                
                await update.message.reply_text(
                    text,
                    parse_mode=ParseMode.HTML,
                    reply_markup=reply_markup
                )
                return
            else:
                await update.message.reply_text("鉂� 效械泻 薪械 薪邪泄写械薪")
                return
        
        # 袩褉芯胁械褉褟械屑 锌褉芯屑芯泻芯写
        else:
            code = arg
            
            # 袩褉芯胁械褉褟械屑 锌褉芯屑芯泻芯写
            reward = db.use_promocode(code, user.id)
            
            if reward > 0:
                user_data['balance'] += reward
                db.update_user(user.id, user_data)
                
                await update.message.reply_text(
                    f"鉁� 袩褉芯屑芯泻芯写 邪泻褌懈胁懈褉芯胁邪薪!\n"
                    f"馃挵 袩芯谢褍褔械薪芯: {format_number(reward)} VsCoin\n"
                    f"馃挸 袙邪褕 斜邪谢邪薪褋: {format_number(user_data['balance'])} VsCoin",
                    parse_mode=ParseMode.HTML
                )
                return
            else:
                # 袝褋谢懈 薪械 锌褉芯屑芯泻芯写, 锌芯泻邪蟹褘胁邪械屑 褋芯芯斜褖械薪懈械
                await update.message.reply_text(
                    f"鉂� 袩褉芯屑芯泻芯写 '{code}' 薪械 薪邪泄写械薪 懈谢懈 褍卸械 斜褘谢 懈褋锌芯谢褜蟹芯胁邪薪\n\n"
                    f"袧邪锌懈褕懈褌械 /help 写谢褟 锌芯谢褍褔械薪懈褟 褋锌懈褋泻邪 泻芯屑邪薪写",
                    parse_mode=ParseMode.HTML
                )
                return
    
    # 袝褋谢懈 薪械褌 邪褉谐褍屑械薪褌芯胁 懈谢懈 邪褉谐褍屑械薪褌 薪械 褉邪褋锌芯蟹薪邪薪, 锌芯泻邪蟹褘胁邪械屑 褋褌邪薪写邪褉褌薪芯械 锌褉懈胁械褌褋褌胁懈械
    welcome_text = (
        "袩褉懈胁械褌 褟 Vmines Bot\n\n"
        "鈿★笍 小泻芯褉芯褌邪泄 胁褉械屑褟 褋芯 屑薪芯泄 懈 锌芯谢褍褔懈 屑邪泻褋懈屑褍屑 胁褘谐芯写褘!\n"
        "小 锌芯屑芯褖褜褞 屑芯懈褏 懈谐褉 褌褘 屑芯卸械褕褜 薪械 褌芯谢褜泻芯 褉邪蟹胁谢械褔褜褋褟, 薪芯 懈 锌褉芯泻邪褔邪褌褜 邪泻褌懈胁薪芯褋褌褜 胁 褋胁芯褢屑 泻邪薪邪谢械 懈谢懈 褔邪褌械. 袠谐褉邪泄 胁 芯写懈薪芯褔泻褍, 褋 写褉褍蟹褜褟屑懈 懈谢懈 褋械屑褜褢泄 鈥� 褋泻褍褔薪芯 褌芯褔薪芯 薪械 斜褍写械褌! 馃幃\n\n"
        "馃敟 效褌芯 屑芯卸薪芯 褋写械谢邪褌褜 锌褉褟屑芯 褋械泄褔邪褋?\n"
        "袩褉芯褋褌芯 薪邪锌懈褕懈 /game 鈥� 懈 屑褘 薪邪褔薪褢屑! 袗 械褋谢懈 褏芯褔械褕褜 褍蟹薪邪褌褜 斜芯谢褜褕械 芯 屑芯懈褏 胁芯蟹屑芯卸薪芯褋褌褟褏, 泻芯屑邪薪写邪 /help 褌械斜械 胁褋褢 褉邪褋褋泻邪卸械褌. 馃槈\n\n"
        "馃幆 袚芯褌芯胁 泻 锌械褉胁芯屑褍 褏芯写褍? 袛邪胁邪泄 褋褘谐褉邪械屑!"
    )
    
    keyboard = [
        [InlineKeyboardButton("袧邪褕 孝袚", url="https://t.me/vsmines"),
        InlineKeyboardButton("袩芯写写械褉卸泻邪", url="https://t.me/Vadim_Speen")]
    ]
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    await update.message.reply_text(welcome_text, reply_markup=reply_markup)

# 孝邪泻卸械 薪褍卸薪芯 芯斜薪芯胁懈褌褜 褎褍薪泻褑懈褞 show_user_checks_menu 写谢褟 锌褉邪胁懈谢褜薪褘褏 褋褋褘谢芯泻:


async def help_command(update: Update, context: ContextTypes.DEFAULT_TYPE):
    # 小芯蟹写邪械屑 泻谢邪胁懈邪褌褍褉褍 褋 泻薪芯锌泻邪屑懈
    keyboard = [
        [InlineKeyboardButton("馃搵 袨褋薪芯胁薪褘械 泻芯屑邪薪写褘", callback_data="help_main")],
        [InlineKeyboardButton("馃幃 袠谐褉芯胁褘械 泻芯屑邪薪写褘", callback_data="help_games")],
        [InlineKeyboardButton("馃摐 袩褉邪胁懈谢邪", url="https://telegra.ph/VminesBot-12-23-2")]
    ]
    
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    help_text = (
        "馃摉 <b>袩芯屑芯褖褜 锌芯 斜芯褌褍</b>\n\n"
        "袙褘斜械褉懈褌械 褉邪蟹写械谢 锌芯屑芯褖懈:"
    )
    
    await update.message.reply_text(help_text, parse_mode=ParseMode.HTML, reply_markup=reply_markup)

async def help_callback(update: Update, context: ContextTypes.DEFAULT_TYPE):
    query = update.callback_query
    data = query.data
    
    if data == "help_main":
        main_commands_text = (
            "馃搵 <b>袨褋薪芯胁薪褘械 泻芯屑邪薪写褘:</b>\n\n"
            "锌褉芯褎懈谢褜 - 袙邪褕 锌褉芯褎懈谢褜\n"
            "斜邪谢邪薪褋 - 袙邪褕 斜邪谢邪薪褋\n"
            "斜芯薪褍褋 - 袝卸械写薪械胁薪褘泄 斜芯薪褍褋\n"
            "褌芯锌 - 孝芯锌 懈谐褉芯泻芯胁\n"
            "锌械褉械胁械褋褌懈 [褋褍屑屑邪] [@username] - 袩械褉械胁械褋褌懈 写械薪褜谐懈\n"
            "锌褉芯屑芯 [泻芯写] - 袗泻褌懈胁懈褉芯胁邪褌褜 锌褉芯屑芯泻芯写\n"
            "蟹邪褉邪斜芯褌邪褌褜 - 袟邪褉邪斜芯褌邪褌褜 斜懈褌泻芯懈薪褘\n"
            "芯斜屑械薪薪懈泻 - P2P 芯斜屑械薪薪懈泻 斜懈褌泻芯懈薪芯胁\n"
            "斜懈蟹薪械褋 - 袩芯泻褍锌泻邪 斜懈蟹薪械褋邪\n"
            "褍锌褉邪胁谢械薪懈械斜懈蟹薪械褋芯屑 - 校锌褉邪胁谢械薪懈械 斜懈蟹薪械褋芯屑\n"
            "斜邪薪泻 - 袘邪薪泻芯胁褋泻懈械 芯锌械褉邪褑懈懈\n"
            "泻褉械写懈褌 - 袩芯谐邪褋懈褌褜 泻褉械写懈褌"
        )
        
        keyboard = [[InlineKeyboardButton("鈼�锔� 袧邪蟹邪写", callback_data="help_back")]]
        reply_markup = InlineKeyboardMarkup(keyboard)
        
        await query.edit_message_text(main_commands_text, parse_mode=ParseMode.HTML, reply_markup=reply_markup)
    
    elif data == "help_games":
        games_commands_text = (
            "馃幃 <b>袠谐褉芯胁褘械 泻芯屑邪薪写褘:</b>\n\n"
            "屑懈薪褘 [褋褌邪胁泻邪] [泻芯谢懈褔械褋褌胁芯 屑懈薪] - 袠谐褉邪 胁 屑懈薪褘\n"
            "褎褍褌斜芯谢 [褋褌邪胁泻邪] - 肖褍褌斜芯谢\n"
            "斜邪褋泻械褌斜芯谢 [褋褌邪胁泻邪] - 袘邪褋泻械褌斜芯谢\n"
            "蟹芯谢芯褌芯 [褋褌邪胁泻邪] - 袠谐褉邪 胁 蟹芯谢芯褌芯\n"
            "褉褍谢械褌泻邪 [褋褌邪胁泻邪] [褑胁械褌/褔懈褋谢芯] - 袪褍谢械褌泻邪\n"
            "21 [褋褌邪胁泻邪] - 袠谐褉邪 21\n"
            "泻芯褋褌懈 [褋褌邪胁泻邪] [褔懈褋谢芯] - 袠谐褉邪 胁 泻芯褋褌懈\n"
            "薪邪 胁褋械 - 袠谐褉邪 薪邪 胁褋械\n"
            "斜邪褕薪褟 [褋褌邪胁泻邪] [泻芯谢懈褔械褋褌胁芯 屑懈薪] - 袠谐褉邪 胁 斜邪褕薪褞\n"
            "锌懈褉邪屑懈写邪 [褋褌邪胁泻邪] [泻芯谢懈褔械褋褌胁芯 锌械褌邪褉写] - 袠谐褉邪 胁 锌懈褉邪屑懈写褍\n"
            "褏懈谢芯 [褋褌邪胁泻邪] - 袠谐褉邪 啸懈谢芯\n"
            "褋褍薪写褍泻 [褋褌邪胁泻邪] - 袠谐褉邪 胁 褋褍薪写褍泻\n"
            "写褍褝谢褜 [褋褌邪胁泻邪] [泻芯谢懈褔械褋褌胁芯 屑懈薪] - 袛褍褝谢褜 褋 写褉褍谐懈屑 懈谐褉芯泻芯屑\n"
            "泻薪斜 [褋褌邪胁泻邪] - 袣邪屑械薪褜-薪芯卸薪懈褑褘-斜褍屑邪谐邪 褋 写褉褍谐懈屑 懈谐褉芯泻芯屑\n\n"
            "鈩癸笍 <b>袛谢褟 懈谐褉 褋 写褉褍谐懈屑 懈谐褉芯泻芯屑 薪褍卸薪芯 芯褌胁械褌懈褌褜 薪邪 械谐芯 褋芯芯斜褖械薪懈械 泻芯屑邪薪写芯泄</b>"
        )
        
        keyboard = [[InlineKeyboardButton("鈼�锔� 袧邪蟹邪写", callback_data="help_back")]]
        reply_markup = InlineKeyboardMarkup(keyboard)
        
        await query.edit_message_text(games_commands_text, parse_mode=ParseMode.HTML, reply_markup=reply_markup)
    
    elif data == "help_back":
        keyboard = [
            [InlineKeyboardButton("馃搵 袨褋薪芯胁薪褘械 泻芯屑邪薪写褘", callback_data="help_main")],
            [InlineKeyboardButton("馃幃 袠谐褉芯胁褘械 泻芯屑邪薪写褘", callback_data="help_games")],
            [InlineKeyboardButton("馃摐 袩褉邪胁懈谢邪", url="https://telegra.ph/VminesBot-12-23-2")]
        ]
        reply_markup = InlineKeyboardMarkup(keyboard)
        
        help_text = "馃摉 <b>袩芯屑芯褖褜 锌芯 斜芯褌褍</b>\n\n袙褘斜械褉懈褌械 褉邪蟹写械谢 锌芯屑芯褖懈:"
        await query.edit_message_text(help_text, parse_mode=ParseMode.HTML, reply_markup=reply_markup)
    
    await query.answer()
async def profile(update: Update, context: ContextTypes.DEFAULT_TYPE):
    user = update.effective_user
    user_data = db.get_user(user.id)
    
    top_users = db.get_top_users(10000)
    user_rank = next((i+1 for i, (uid, _) in enumerate(top_users) if uid == str(user.id)), 99999)
    
    business_name = user_data.get('business', '袧械褌褍')
    if business_name != '袧械褌褍':
        business_info = BUSINESSES.get(business_name, {})
        business_name = business_info.get('name', '袧械褌褍')
    
    profile_text = (
        f"馃啍 袩褉芯褎懈谢褜: {user.id}\n"
        "路路路路路路路路路路路路路路路路路路路路路\n"
        f"鈹� 馃懁 {user.full_name}\n"
        f"鈹� 鈿★笍 小褌邪褌褍褋: {user_data['status']}\n"
        f"鈹� 馃幃 小褘谐褉邪薪芯 懈谐褉: {format_number(user_data['games_played'])}\n"
        f"鈹� 馃弳 袦械褋褌芯 胁 褌芯锌械: {format_number(user_rank)}\n"
        f"鈹� 馃煝 袙褘懈谐褉邪薪芯: {format_number(user_data['won_amount'])} Vscoin\n"
        f"鈹� 馃搲 袩褉芯懈谐褉邪薪芯: {format_number(user_data['lost_amount'])} Vscoin\n"
        f"鈹� 馃獧 袘懈褌泻芯懈薪褘: {user_data.get('bitcoin_balance', 0)}\n"
        f"鈹� 馃彚 袘懈蟹薪械褋: {business_name}\n"
        f"馃搮 袛邪褌邪 褉械谐懈褋褌褉邪褑懈懈: {user_data['registration_date']}\n"
        "路路路路路路路路路路路路路路路路路路路路路\n"
        f"馃挵 袘邪谢邪薪褋: {format_number(user_data['balance'])} Vscoin"
    )
    
    await update.message.reply_text(profile_text)

async def balance(update: Update, context: ContextTypes.DEFAULT_TYPE):
    user = update.effective_user
    user_data = db.get_user(user.id)
    
    balance_text = (
        f"馃挵袘邪谢邪薪褋: {format_number(user_data['balance'])} Vscoin\n"
        f"馃獧袘懈褌泻芯懈薪褘: {user_data.get('bitcoin_balance', 0)}\n"
        "路路路路路路路路路路路路路路路路路路路路路\n"
        f"馃挘 小褘谐褉邪薪芯 懈谐褉: {format_number(user_data['games_played'])}\n"
        f"馃椏 袩褉芯懈谐褉邪薪芯 Vscoin: {format_number(user_data['lost_amount'])}"
    )
    
    # 袩褉芯胁械褉褟械屑 写芯褋褌褍锌薪芯褋褌褜 斜芯薪褍褋邪 (褌械锌械褉褜 1 褔邪褋)
    now = datetime.datetime.now()
    can_get_bonus = True
    
    if user_data['last_bonus']:
        last_bonus = datetime.datetime.strptime(user_data['last_bonus'], "%Y-%m-%d %H:%M:%S")
        time_diff = now - last_bonus
        
        if time_diff.total_seconds() < 3600:  # 1 褔邪褋
            can_get_bonus = False
            next_bonus = last_bonus + datetime.timedelta(hours=1)
            time_left = next_bonus - now
            minutes = time_left.seconds // 60
            seconds = time_left.seconds % 60
            
            balance_text += f"\n路路路路路路路路路路路路路路路路路路路路路\n鈴� 小谢械写褍褞褖懈泄 斜芯薪褍褋 褔械褉械蟹: {minutes} 屑懈薪 {seconds} 褋械泻"
    
    keyboard = [
        [InlineKeyboardButton("馃巵 袘芯薪褍褋", callback_data="balance_bonus")] if can_get_bonus else [],
        [InlineKeyboardButton("馃獧 袟邪褉邪斜芯褌邪褌褜", callback_data="balance_earn")]
    ]
    # 校斜懈褉邪械屑 锌褍褋褌褘械 褋褌褉芯泻懈
    keyboard = [row for row in keyboard if row]
    
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    await update.message.reply_text(balance_text, reply_markup=reply_markup)

# 4. 袨斜薪芯胁懈褌械 芯斜褉邪斜芯褌褔懈泻 泻薪芯锌泻懈 斜芯薪褍褋邪 胁 斜邪谢邪薪褋械:
async def balance_callback(update: Update, context: ContextTypes.DEFAULT_TYPE):
    query = update.callback_query
    user = query.from_user
    
    if query.data == "balance_bonus":
        user_data = db.get_user(user.id)
        
        # 袩褉芯胁械褉褟械屑 写芯褋褌褍锌薪芯褋褌褜 斜芯薪褍褋邪 (1 褔邪褋)
        now = datetime.datetime.now()
        
        if user_data['last_bonus']:
            last_bonus = datetime.datetime.strptime(user_data['last_bonus'], "%Y-%m-%d %H:%M:%S")
            time_diff = now - last_bonus
            
            if time_diff.total_seconds() < 3600:  # 1 褔邪褋
                next_bonus = last_bonus + datetime.timedelta(hours=1)
                time_left = next_bonus - now
                minutes = time_left.seconds // 60
                seconds = time_left.seconds % 60
                
                await query.answer(
                    f"鈴� 袘芯薪褍褋 屑芯卸薪芯 锌芯谢褍褔懈褌褜 褔械褉械蟹 {minutes} 屑懈薪 {seconds} 褋械泻", 
                    show_alert=True
                )
                return
        
        # 袙褘写邪械屑 斜芯薪褍褋
        bonus_amount = random.randint(BONUS_AMOUNT[0], BONUS_AMOUNT[1])
        user_data['balance'] += bonus_amount
        user_data['last_bonus'] = now.strftime("%Y-%m-%d %H:%M:%S")
        db.update_user(user.id, user_data)
        
        # 袨斜薪芯胁谢褟械屑 褋芯芯斜褖械薪懈械
        balance_text = (
            f"馃挵袘邪谢邪薪褋: {format_number(user_data['balance'])} Vscoin\n"
            f"馃獧袘懈褌泻芯懈薪褘: {user_data.get('bitcoin_balance', 0)}\n"
            "路路路路路路路路路路路路路路路路路路路路路\n"
            f"馃挘 小褘谐褉邪薪芯 懈谐褉: {format_number(user_data['games_played'])}\n"
            f"馃椏 袩褉芯懈谐褉邪薪芯 Vscoin: {format_number(user_data['lost_amount'])}\n"
            "路路路路路路路路路路路路路路路路路路路路路\n"
            f"馃帀 袩芯谢褍褔械薪 斜芯薪褍褋: {format_number(bonus_amount)} Vscoin!\n"
            f"鈴� 小谢械写褍褞褖懈泄 斜芯薪褍褋 褔械褉械蟹 1 褔邪褋"
        )
        
        # 袨斜薪芯胁谢褟械屑 泻谢邪胁懈邪褌褍褉褍 (褍斜懈褉邪械屑 泻薪芯锌泻褍 斜芯薪褍褋邪)
        keyboard = [[InlineKeyboardButton("馃獧 袟邪褉邪斜芯褌邪褌褜 斜懈褌泻芯懈薪褘", callback_data="balance_earn")]]
        reply_markup = InlineKeyboardMarkup(keyboard)
        
        await query.edit_message_text(balance_text, reply_markup=reply_markup)
        await query.answer(f"馃巵 袘芯薪褍褋: {format_number(bonus_amount)} Vscoin!")
        
    elif query.data == "balance_earn":
        fake_update = Update(update.update_id, message=query.message)
        await earn_command(fake_update, context)
       
  

        await query.answer()
    # 袧械 胁褘蟹褘胁邪械屑 query.answer() 蟹写械褋褜, 褌邪泻 泻邪泻 芯薪 褍卸械 胁褘蟹胁邪薪 胁褘褕械

async def bonus(update: Update, context: ContextTypes.DEFAULT_TYPE):
    user = update.effective_user
    user_data = db.get_user(user.id)
    
    now = datetime.datetime.now()
    
    # 袩褉芯胁械褉褟械屑, 锌芯谢褍褔邪谢 谢懈 锌芯谢褜蟹芯胁邪褌械谢褜 斜芯薪褍褋 胁 锌芯褋谢械写薪懈泄 褔邪褋
    if user_data.get('last_bonus'):
        last_bonus = datetime.datetime.strptime(user_data['last_bonus'], "%Y-%m-%d %H:%M:%S")
        time_diff = now - last_bonus
        
        if time_diff.total_seconds() < 3600:  # 1 褔邪褋 = 3600 褋械泻褍薪写
            # 袙褘褔懈褋谢褟械屑 胁褉械屑褟 写芯 褋谢械写褍褞褖械谐芯 斜芯薪褍褋邪
            next_bonus = last_bonus + datetime.timedelta(hours=1)
            time_left = next_bonus - now
            minutes = time_left.seconds // 60
            seconds = time_left.seconds % 60
            
            # 小褔懈褌邪械屑 褋泻芯谢褜泻芯 胁褋械谐芯 斜芯薪褍褋芯胁 褋芯斜褉邪薪芯
            total_bonuses = user_data.get('total_bonuses', 0)
            
            # 肖芯褉屑懈褉褍械屑 褋芯芯斜褖械薪懈械
            message = (
                f"馃巵 <a href='tg://user?id={user.id}'>{user.full_name}</a>, 褌褘 褍卸械 锌芯谢褍褔懈谢 褋胁芯泄 斜芯薪褍褋!\n"
                f"袙褋械谐芯 褋芯斜褉邪薪芯: {total_bonuses}\n"
                f"袩褉懈褏芯写懈 褔械褉械蟹 {minutes} 屑. {seconds} 褋. 鈴砛n"
                f"路路路路路路路路路路路路路路路路路路路路路\n"
                f"馃挵袘邪谢邪薪褋: {format_number(user_data['balance'])} Vscoin\n\n"
                f"鈩癸笍 孝邪泻卸械 褌褘 屑芯卸械褕褜 褋芯斜褉邪褌褜 褋谢械写褍褞褖懈械 斜芯薪褍褋褘 馃憞"
            )
            
            # 小芯蟹写邪械屑 泻薪芯锌泻褍 写谢褟 械卸械写薪械胁薪芯谐芯 斜芯薪褍褋邪
            keyboard = [[InlineKeyboardButton("馃巵 袝卸械写薪械胁薪褘泄 斜芯薪褍褋", callback_data="daily_bonus")]]
            reply_markup = InlineKeyboardMarkup(keyboard)
            
            await update.message.reply_text(
                message,
                parse_mode=ParseMode.HTML,
                reply_markup=reply_markup,
                disable_web_page_preview=True
            )
            return
    
    # 袝褋谢懈 斜芯薪褍褋 屑芯卸薪芯 锌芯谢褍褔懈褌褜
    bonus_amount = random.randint(BONUS_AMOUNT[0], BONUS_AMOUNT[1])
    user_data['balance'] += bonus_amount
    user_data['last_bonus'] = now.strftime("%Y-%m-%d %H:%M:%S")
    
    # 袨斜薪芯胁谢褟械屑 褋褔械褌褔懈泻 斜芯薪褍褋芯胁
    total_bonuses = user_data.get('total_bonuses', 0) + 1
    user_data['total_bonuses'] = total_bonuses
    
    db.update_user(user.id, user_data)
    
    # 肖芯褉屑懈褉褍械屑 褋芯芯斜褖械薪懈械 芯 锌芯谢褍褔械薪懈懈 斜芯薪褍褋邪
    message = (
        f"馃巵 <a href='tg://user?id={user.id}'>{user.full_name}</a>, 褌械斜械 斜褘谢 胁褘写邪薪 斜芯薪褍褋 胁 褉邪蟹屑械褉械: {format_number(bonus_amount)} Vscoin!\n"
        f"路路路路路路路路路路路路路路路路路路路路路\n"
        f"馃挵袘邪谢邪薪褋: {format_number(user_data['balance'])} Vscoin\n\n"
        f"鈩癸笍 孝邪泻卸械 褌褘 屑芯卸械褕褜 褋芯斜褉邪褌褜 褋谢械写褍褞褖懈械 斜芯薪褍褋褘 馃憞"
    )
    
    # 小芯蟹写邪械屑 泻薪芯锌泻褍 写谢褟 械卸械写薪械胁薪芯谐芯 斜芯薪褍褋邪
    keyboard = [[InlineKeyboardButton("馃巵 袝卸械写薪械胁薪褘泄 斜芯薪褍褋", callback_data="daily_bonus")]]
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    await update.message.reply_text(
        message,
        parse_mode=ParseMode.HTML,
        reply_markup=reply_markup,
        disable_web_page_preview=True
    )

async def daily_bonus_callback(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """袨斜褉邪斜芯褌褔懈泻 泻薪芯锌泻懈 械卸械写薪械胁薪芯谐芯 斜芯薪褍褋邪"""
    query = update.callback_query
    await query.answer()
    
    user = query.from_user
    user_data = db.get_user(user.id)
    
    # 袩褉芯胁械褉褟械屑, 锌芯谢褍褔邪谢 谢懈 锌芯谢褜蟹芯胁邪褌械谢褜 械卸械写薪械胁薪褘泄 斜芯薪褍褋 褋械谐芯写薪褟
    now = datetime.datetime.now()
    today = now.strftime("%Y-%m-%d")
    
    last_daily_bonus = user_data.get('last_daily_bonus', '')
    
    if last_daily_bonus == today:
        # 校卸械 锌芯谢褍褔邪谢 斜芯薪褍褋 褋械谐芯写薪褟
        await query.edit_message_text(
            f"馃巵 <a href='tg://user?id={user.id}'>{user.full_name}</a>, 褌褘 褍卸械 锌芯谢褍褔懈谢 械卸械写薪械胁薪褘泄 斜芯薪褍褋 褋械谐芯写薪褟!\n"
            f"袩褉懈褏芯写懈 蟹邪胁褌褉邪 蟹邪 薪芯胁褘屑 斜芯薪褍褋芯屑 鈴砛n"
            f"路路路路路路路路路路路路路路路路路路路路路\n"
            f"馃挵袘邪谢邪薪褋: {format_number(user_data['balance'])} Vscoin",
            parse_mode=ParseMode.HTML,
            disable_web_page_preview=True
        )
        return
    
    # 小芯蟹写邪械屑 懈谐褉褍 褋 袪袗袧袛袨袦袧蝎袦袠 锌褉懈蟹邪屑懈 胁 泻邪卸写芯泄 褟褔械泄泻械
    # 袣邪卸写邪褟 褟褔械泄泻邪 锌芯谢褍褔邪械褌 褋谢褍褔邪泄薪褘泄 锌褉懈蟹 懈蟹 褋锌懈褋泻邪 [1000, 2500, 5000]
    prizes = []
    possible_prizes = [1000, 2500, 5000]
    
    for i in range(3):
        # 袛谢褟 泻邪卸写芯泄 褟褔械泄泻懈 胁褘斜懈褉邪械屑 褋谢褍褔邪泄薪褘泄 锌褉懈蟹
        prize = random.choice(possible_prizes)
        prizes.append(prize)
    
    # 小芯褏褉邪薪褟械屑 锌褉懈蟹褘 胁 袘袛 锌芯谢褜蟹芯胁邪褌械谢褟
    user_data['daily_bonus_prizes'] = prizes
    db.update_user(user.id, user_data)
    
    # 小芯蟹写邪械屑 泻薪芯锌泻懈 褋 褋械泄褎邪屑懈
    keyboard = [
        [
            InlineKeyboardButton("馃捈", callback_data="daily_cell_0"),
            InlineKeyboardButton("馃捈", callback_data="daily_cell_1"),
            InlineKeyboardButton("馃捈", callback_data="daily_cell_2")
        ]
    ]
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    await query.edit_message_text(
        f"馃巵 <a href='tg://user?id={user.id}'>{user.full_name}</a>, 胁褘斜械褉懈 芯写懈薪 褋械泄褎!\n"
        f"袙 泻邪卸写芯屑 褋械泄褎械 袪袗袧袛袨袦袧蝎袡 锌褉懈蟹!\n"
        f"路路路路路路路路路路路路路路路路路路路路路\n"
        f"馃挵袘邪谢邪薪褋: {format_number(user_data['balance'])} Vscoin",
        parse_mode=ParseMode.HTML,
        reply_markup=reply_markup,
        disable_web_page_preview=True
    )

async def daily_cell_callback(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """袨斜褉邪斜芯褌褔懈泻 胁褘斜芯褉邪 褟褔械泄泻懈"""
    query = update.callback_query
    data = query.data
    
    await query.answer()
    
    # 袩芯谢褍褔邪械屑 懈薪写械泻褋 胁褘斜褉邪薪薪芯泄 褟褔械泄泻懈
    cell_index = int(data.split('_')[2])
    
    user = query.from_user
    user_data = db.get_user(user.id)
    
    # 袩褉芯胁械褉褟械屑, 锌芯谢褍褔邪谢 谢懈 褍卸械 斜芯薪褍褋 褋械谐芯写薪褟
    now = datetime.datetime.now()
    today = now.strftime("%Y-%m-%d")
    
    last_daily_bonus = user_data.get('last_daily_bonus', '')
    
    if last_daily_bonus == today:
        await query.answer("鉂� 袙褘 褍卸械 锌芯谢褍褔懈谢懈 械卸械写薪械胁薪褘泄 斜芯薪褍褋 褋械谐芯写薪褟!")
        return
    
    # 袩芯谢褍褔邪械屑 褋芯褏褉邪薪械薪薪褘械 锌褉懈蟹褘 懈蟹 袘袛
    prizes = user_data.get('daily_bonus_prizes', [])
    
    # 袝褋谢懈 锌褉懈蟹褘 薪械 薪邪泄写械薪褘, 谐械薪械褉懈褉褍械屑 薪芯胁褘械 袪袗袧袛袨袦袧蝎袝
    if not prizes or len(prizes) != 3:
        possible_prizes = [1000, 2500, 5000]
        prizes = []
        for i in range(3):
            prizes.append(random.choice(possible_prizes))
    
    # 袩芯谢褍褔邪械屑 锌褉懈蟹 懈蟹 胁褘斜褉邪薪薪芯泄 褟褔械泄泻懈
    if cell_index < 0 or cell_index >= len(prizes):
        await query.answer("鉂� 袨褕懈斜泻邪: 薪械胁械褉薪邪褟 褟褔械泄泻邪")
        return
    
    prize = prizes[cell_index]
    
    # 袧邪褔懈褋谢褟械屑 锌褉懈蟹 锌芯谢褜蟹芯胁邪褌械谢褞
    user_data['balance'] += prize
    user_data['last_daily_bonus'] = today
    
    # 袨褔懈褖邪械屑 锌褉懈蟹褘 懈蟹 袘袛
    user_data['daily_bonus_prizes'] = []
    
    db.update_user(user.id, user_data)
    
    # 小芯蟹写邪械屑 芯斜薪芯胁谢械薪薪褘械 泻薪芯锌泻懈
    keyboard_buttons = []
    for i in range(3):
        if i == cell_index:
            # 袩芯泻邪蟹褘胁邪械屑 胁褘斜褉邪薪薪褍褞 褟褔械泄泻褍 褋 锌褉懈蟹芯屑
            keyboard_buttons.append(InlineKeyboardButton(f"{prize} Vscoin", callback_data="daily_finished"))
        else:
            # 袩芯泻邪蟹褘胁邪械屑 写褉褍谐懈械 褟褔械泄泻懈 蟹邪泻褉褘褌褘屑懈
            keyboard_buttons.append(InlineKeyboardButton("馃捈", callback_data="daily_finished"))
    
    keyboard = [keyboard_buttons]
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    # 袨褌锌褉邪胁谢褟械屑 褉械蟹褍谢褜褌邪褌
    await query.edit_message_text(
        f"馃帀 <a href='tg://user?id={user.id}'>{user.full_name}</a>, 褌褘 褍褋锌械褕薪芯 锌芯谢褍褔懈谢 械卸械写薪械胁薪褘泄 斜芯薪褍褋!\n"
        f"袙 褟褔械泄泻械 谢械卸邪谢芯: {format_number(prize)} Vscoin\n"
        f"路路路路路路路路路路路路路路路路路路路路路\n"
        f"馃挵袘邪谢邪薪褋: {format_number(user_data['balance'])} Vscoin",
        parse_mode=ParseMode.HTML,
        reply_markup=reply_markup,
        disable_web_page_preview=True
    )



async def top(update: Update, context: ContextTypes.DEFAULT_TYPE):
    user = update.effective_user
    
    # 袨斜薪芯胁谢褟械屑 username 褌械泻褍褖械谐芯 锌芯谢褜蟹芯胁邪褌械谢褟 胁 袘袛
    user_data = db.get_user(user.id)
    if user.username:
        user_data['username'] = user.username
    else:
        user_data['username'] = user.full_name
    db.update_user(user.id, user_data)
    
    # 袩芯谢褍褔邪械屑 褌芯锌
    top_users = db.get_top_users(10)
    
    if not top_users:
        await update.message.reply_text("馃搳 袩芯泻邪 薪械褌 懈谐褉芯泻芯胁 胁 褌芯锌械")
        return
    
    # 袩芯谢褍褔邪械屑 屑械褋褌芯 褌械泻褍褖械谐芯 锌芯谢褜蟹芯胁邪褌械谢褟 胁 芯斜褖械屑 褉械泄褌懈薪谐械
    all_users = db.get_top_users(10000)
    user_rank = next((i+1 for i, (uid, _) in enumerate(all_users) if uid == str(user.id)), 99999)
    
    # 袨锌褉械写械谢褟械屑 褝屑芯写蟹懈 写谢褟 屑械褋褌
    medal_emojis = ["馃", "馃", "馃", "馃弲", "馃弲", "馃弲", "馃弲", "馃弲", "馃弲", "馃弲"]
    
    top_text = "馃弳 <b>袦袠袪袨袙袨袡 孝袨袩 袩袨 VSCOIN</b>\n\n"
    
    for i, (user_id, user_data_item) in enumerate(top_users, 0):
        if i < len(medal_emojis):
            medal = medal_emojis[i]
        
        # 袩芯谢褍褔邪械屑 懈屑褟 锌芯谢褜蟹芯胁邪褌械谢褟 懈蟹 袘袛
        username = user_data_item.get('username', '')
        
        # 袝褋谢懈 胁 袘袛 薪械褌 username, 锌褘褌邪械屑褋褟 锌芯谢褍褔懈褌褜 懈屑褟 锌芯谢褜蟹芯胁邪褌械谢褟 懈蟹 Telegram
        if not username or username == '':
            try:
                # 袩褉芯斜褍械屑 锌芯谢褍褔懈褌褜 懈薪褎芯褉屑邪褑懈褞 芯 锌芯谢褜蟹芯胁邪褌械谢械
                chat_user = await context.bot.get_chat(int(user_id))
                username = chat_user.username or chat_user.full_name
                
                # 小芯褏褉邪薪褟械屑 胁 袘袛
                user_data_item['username'] = username
                db.update_user(int(user_id), user_data_item)
            except:
                # 袝褋谢懈 薪械 锌芯谢褍褔懈谢芯褋褜, 懈褋锌芯谢褜蟹褍械屑 ID
                username = f"ID:{user_id}"
        
        # 袨斜褉械蟹邪械屑 褋谢懈褕泻芯屑 写谢懈薪薪褘械 懈屑械薪邪
        if len(username) > 20:
            username = username[:18] + "..."
        
        # 袛械谢邪械屑 薪懈泻 泻谢懈泻邪斜械谢褜薪褘屑 (褋懈薪懈屑 褑胁械褌芯屑)
        # 袩褉芯胁械褉褟械屑, 械褋褌褜 谢懈 褍 锌芯谢褜蟹芯胁邪褌械谢褟 username 胁 Telegram
        try:
            chat_user = await context.bot.get_chat(int(user_id))
            if chat_user.username:
                # 袝褋谢懈 械褋褌褜 username 胁 Telegram, 写械谢邪械屑 褋褋褘谢泻褍
                display_name = f'<a href="tg://user?id={user_id}">{username}</a>'
            else:
                # 袝褋谢懈 薪械褌 username, 锌褉芯褋褌芯 懈屑褟
                display_name = username
        except:
            # 袝褋谢懈 芯褕懈斜泻邪, 锌褉芯褋褌芯 锌芯泻邪蟹褘胁邪械屑 懈屑褟
            display_name = username
        
        top_text += f"{medal} {i+1}.  {display_name} | {format_number(user_data_item['balance'])} Vscoin\n"
    
    # 袛芯斜邪胁谢褟械屑 屑械褋褌芯 褌械泻褍褖械谐芯 锌芯谢褜蟹芯胁邪褌械谢褟
    if user_rank <= 10000:
        rank_emoji = "馃帠" if user_rank <= 100 else "馃搳"
        # 袛谢褟 褌械泻褍褖械谐芯 锌芯谢褜蟹芯胁邪褌械谢褟 胁褋械谐写邪 写械谢邪械屑 褋褋褘谢泻褍
        user_display = f'<a href="tg://user?id={user.id}">{user.full_name}</a>'
        top_text += f"\n{rank_emoji}  {user_rank}.  {user_display} | {format_number(user_data['balance'])} Vscoin - 胁邪褕械 屑械褋褌芯"
    else:
        user_display = f'<a href="tg://user?id={user.id}">{user.full_name}</a>'
        top_text += f"\n馃搳 袙褘 械褖械 薪械 胁 褉械泄褌懈薪谐械 | {user_display} | {format_number(user_data['balance'])} Vscoin"
    
    top_text += f"\n\n鈴� <i>袨斜薪芯胁谢械薪芯: {datetime.datetime.now().strftime('%d.%m.%Y %H:%M')}</i>"
    
    keyboard = [[InlineKeyboardButton("馃攧 袨斜薪芯胁懈褌褜 褌芯锌", callback_data="refresh_top")]]
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    try:
        await update.message.reply_text(
            top_text, 
            parse_mode=ParseMode.HTML,
            reply_markup=reply_markup,
            disable_web_page_preview=True
        )
    except Exception as e:
        print(f"袨褕懈斜泻邪 芯褌锌褉邪胁泻懈 褌芯锌邪: {e}")
        # 袪械蟹械褉胁薪褘泄 胁邪褉懈邪薪褌 - 锌褉芯褋褌芯泄 褌械泻褋褌
        simple_text = "馃弳 孝袨袩 袠袚袪袨袣袨袙\n\n"
        for i, (_, user_data_item) in enumerate(top_users[:5], 1):
            username = user_data_item.get('username', '袠谐褉芯泻')[:15]
            if not username or username == '':
                username = "袠谐褉芯泻"
            balance = format_number(user_data_item.get('balance', 0))
            simple_text += f"{i}. {username}: {balance} Vscoin\n"
        
        simple_text += f"\n袙邪褕械 屑械褋褌芯: {user_rank}\n袙邪褕 斜邪谢邪薪褋: {format_number(user_data.get('balance', 0))} Vscoin"
        await update.message.reply_text(simple_text, reply_markup=reply_markup)
async def refresh_top_callback(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """袨斜褉邪斜芯褌褔懈泻 泻薪芯锌泻懈 芯斜薪芯胁谢械薪懈褟 褌芯锌邪"""
    query = update.callback_query
    user = query.from_user
    
    # 小芯蟹写邪械屑 薪芯胁芯械 褋芯芯斜褖械薪懈械-芯斜薪芯胁谢械薪懈械
    fake_message = type('obj', (object,), {
        'chat_id': query.message.chat_id,
        'message_id': query.message.message_id,
        'from_user': user,
        'reply_text': update.message.reply_text if hasattr(update, 'message') else None,
        'reply_to_message': None,
        'text': '/top',
        'entities': []
    })()
    
    fake_update = Update(update.update_id, message=fake_message)
    
    # 校写邪谢褟械屑 褋褌邪褉芯械 褋芯芯斜褖械薪懈械
    try:
        await query.message.delete()
    except:
        pass
    
    # 袙褘蟹褘胁邪械屑 泻芯屑邪薪写褍 top
    await top(fake_update, context)
    await query.answer("孝芯锌 芯斜薪芯胁谢械薪! 馃攧")
async def give_money(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """校谢褍褔褕械薪薪邪褟 泻芯屑邪薪写邪 锌械褉械胁芯写邪 写械薪械谐"""
    user = update.effective_user
    user_data = db.get_user(user.id)
    
    # 袝褋谢懈 褝褌芯 芯褌胁械褌 薪邪 褋芯芯斜褖械薪懈械
    if update.message.reply_to_message:
        receiver = update.message.reply_to_message.from_user
        
        if len(context.args) < 1:
            await update.message.reply_text(
                "鉂� 袠褋锌芯谢褜蟹芯胁邪薪懈械: 芯褌胁械褌褜褌械 薪邪 褋芯芯斜褖械薪懈械 锌芯谢褜蟹芯胁邪褌械谢褟 褋 '/锌械褉械写邪褌褜 [褋褍屑屑邪]'"
            )
            return
        
        amount_text = context.args[0].lower()
        
        if amount_text == '胁褋械' or amount_text == 'all':
            amount = user_data['balance']
            if amount <= 0:
                await update.message.reply_text("鉂� 校 胁邪褋 薪械褌 写械薪械谐 写谢褟 锌械褉械胁芯写邪")
                return
            
            # 袩袨袛孝袙袝袪袞袛袝袧袠袝 写谢褟 锌械褉械胁芯写邪 "胁褋械"
            context.user_data[f'transfer_{user.id}'] = {
                'receiver_id': receiver.id,
                'receiver_name': receiver.full_name,
                'amount': amount,
                'is_all': True
            }
            
            # 袪邪褋褔械褌 泻芯屑懈褋褋懈懈
            commission = int(amount * 0.15)  # 15% 泻芯屑懈褋褋懈褟
            received_amount = amount - commission
            
            # 袣薪芯锌泻懈 锌芯写褌胁械褉卸写械薪懈褟
            keyboard = [
                [InlineKeyboardButton("鉁� 袛邪", callback_data=f"transfer_confirm_{user.id}"),
                 InlineKeyboardButton("鉂� 袧械褌", callback_data=f"transfer_cancel_{user.id}")]
            ]
            reply_markup = InlineKeyboardMarkup(keyboard)
            
            # 小懈薪懈械 薪懈泻懈
            user_link = f'<a href="tg://user?id={user.id}">{user.full_name}</a>'
            receiver_link = f'<a href="tg://user?id={receiver.id}">{receiver.full_name}</a>'
            
            await update.message.reply_text(
                f"鉂� {user_link}, 褌褘 褌芯褔薪芯 褏芯褔械褕褜 锌械褉械写邪褌褜 {format_number(amount)} VsCoin 懈谐褉芯泻褍 {receiver_link}?\n"
                f"馃捀 袣芯屑懈褋褋懈褟: {format_number(commission)} VsCoin\n"
                f"馃摜 袩芯谢褍褔懈褌: {format_number(received_amount)} VsCoin",
                parse_mode=ParseMode.HTML,
                reply_markup=reply_markup
            )
            return
        
        else:
            # 袨斜褘褔薪褘泄 锌械褉械胁芯写
            try:
                amount = parse_bet(amount_text, user_data['balance'])
            except:
                await update.message.reply_text("鉂� 袧械胁械褉薪褘泄 褎芯褉屑邪褌 褋褍屑屑褘")
                return
    else:
        # 袩械褉械胁芯写 褔械褉械蟹 褍锌芯屑懈薪邪薪懈械
        if len(context.args) < 2:
            await update.message.reply_text(
                "鉂� 袠褋锌芯谢褜蟹芯胁邪薪懈械:\n"
                "1. 袨褌胁械褌褜褌械 薪邪 褋芯芯斜褖械薪懈械 褋 '/锌械褉械写邪褌褜 [褋褍屑屑邪]'\n"
                "2. '/锌械褉械写邪褌褜 [褋褍屑屑邪] @username'"
            )
            return
        
        try:
            amount = parse_bet(context.args[0], user_data['balance'])
            receiver_username = context.args[1].replace('@', '')
        except:
            await update.message.reply_text("鉂� 袧械胁械褉薪褘泄 褎芯褉屑邪褌 褋褍屑屑褘")
            return
        
        # 袩芯懈褋泻 锌芯谢褍褔邪褌械谢褟
        receiver_id = None
        receiver_name = ""
        
        # 小薪邪褔邪谢邪 懈褖械屑 锌芯 username
        for uid, data in db.data.items():
            if data.get('username', '').lower() == receiver_username.lower():
                receiver_id = int(uid)
                receiver_name = data.get('username', receiver_username)
                break
        
        # 袝褋谢懈 薪械 薪邪褕谢懈, 锌褉芯斜褍械屑 泻邪泻 ID
        if not receiver_id and receiver_username.isdigit():
            receiver_id = int(receiver_username)
            if str(receiver_id) in db.data:
                receiver_name = db.data[str(receiver_id)].get('username', '袠谐褉芯泻')
        
        if not receiver_id:
            await update.message.reply_text("鉂� 袩芯谢褜蟹芯胁邪褌械谢褜 薪械 薪邪泄写械薪")
            return
        
        receiver = await context.bot.get_chat(receiver_id)
    
    # 袩褉芯胁械褉泻懈 写谢褟 芯斜褘褔薪芯谐芯 锌械褉械胁芯写邪
    if amount <= 0:
        await update.message.reply_text("鉂� 小褍屑屑邪 写芯谢卸薪邪 斜褘褌褜 斜芯谢褜褕械 0")
        return
    
    if user_data['balance'] < amount:
        await update.message.reply_text(f"鉂� 袧械写芯褋褌邪褌芯褔薪芯 褋褉械写褋褌胁. 袛芯褋褌褍锌薪芯: {format_number(user_data['balance'])} VsCoin")
        return
    
    if user.id == receiver.id:
        await update.message.reply_text("鉂� 袧械谢褜蟹褟 锌械褉械胁芯写懈褌褜 写械薪褜谐懈 褋邪屑芯屑褍 褋械斜械")
        return
    
    # 袪邪褋褔械褌 泻芯屑懈褋褋懈懈 (15%)
    commission = int(amount * 0.15)
    received_amount = amount - commission
    
    # 袛谢褟 褋褍屑屑褘 "胁褋械" 褍卸械 锌芯泻邪蟹邪谢懈 锌芯写褌胁械褉卸写械薪懈械, 写谢褟 芯斜褘褔薪芯泄 褋褍屑屑褘 写械谢邪械屑 褋褉邪蟹褍
    if amount_text != '胁褋械' and amount_text != 'all':
        # 袙褘锌芯谢薪褟械屑 锌械褉械胁芯写 褋褉邪蟹褍
        user_data['balance'] -= amount
        receiver_data = db.get_user(receiver.id)
        receiver_data['balance'] += received_amount
        
        db.update_user(user.id, user_data)
        db.update_user(receiver.id, receiver_data)
        
        # 肖芯褉屑邪褌懈褉褍械屑 褋芯芯斜褖械薪懈械
        user_link = f'<a href="tg://user?id={user.id}">{user.full_name}</a>'
        receiver_link = f'<a href="tg://user?id={receiver.id}">{receiver.full_name}</a>'
        
        await update.message.reply_text(
            f"鉃★笍 {user_link} 锌械褉械写邪谢(-邪) {format_number(amount)} VsCoin 懈谐褉芯泻褍 {receiver_link}.\n"
            f"馃捀 袣芯屑懈褋褋懈褟: {format_number(commission)} VsCoin\n"
            f"路路路路路路路路路路路路路路路路路路路路路\n"
            f"馃挵 袘邪谢邪薪褋: {format_number(user_data['balance'])} VsCoin",
            parse_mode=ParseMode.HTML
        )
        
        # 校胁械写芯屑谢褟械屑 锌芯谢褍褔邪褌械谢褟
        try:
            await context.bot.send_message(
                chat_id=receiver.id,
                text=f"馃捀 袙邪屑 锌械褉械胁械谢懈 {format_number(received_amount)} VsCoin 芯褌 {user.full_name}\n"
                     f"馃挵 袙邪褕 斜邪谢邪薪褋: {format_number(receiver_data['balance'])} VsCoin"
            )
        except:
            pass

async def give_callback(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """袨斜褉邪斜芯褌褔懈泻 泻薪芯锌芯泻 锌芯写褌胁械褉卸写械薪懈褟 锌械褉械胁芯写邪"""
    query = update.callback_query
    user = query.from_user
    data = query.data
    
    # 袠蟹胁谢械泻邪械屑 user_id 懈 写械泄褋褌胁懈械
    parts = data.split('_')
    action = parts[1]
    transfer_user_id = int(parts[2])
    
    # 袩褉芯胁械褉褟械屑, 褔褌芯 褝褌芯 褌芯褌 卸械 锌芯谢褜蟹芯胁邪褌械谢褜
    if user.id != transfer_user_id:
        await query.answer("鉂� 协褌芯 薪械 胁邪褕械 锌芯写褌胁械褉卸写械薪懈械")
        return
    
    transfer_key = f'transfer_{user.id}'
    
    if action == "cancel":
        # 袨褌屑械薪邪 锌械褉械胁芯写邪
        if transfer_key in context.user_data:
            del context.user_data[transfer_key]
        
        await query.edit_message_text("鉂� 袩械褉械胁芯写 芯褌屑械薪械薪")
        await query.answer()
        return
    
    elif action == "confirm":
        # 袩芯写褌胁械褉卸写械薪懈械 锌械褉械胁芯写邪
        if transfer_key not in context.user_data:
            await query.edit_message_text("鉂� 袛邪薪薪褘械 锌械褉械胁芯写邪 褍褋褌邪褉械谢懈")
            await query.answer()
            return
        
        transfer_data = context.user_data[transfer_key]
        receiver_id = transfer_data['receiver_id']
        receiver_name = transfer_data['receiver_name']
        amount = transfer_data['amount']
        
        user_data = db.get_user(user.id)
        
        # 袩褉芯胁械褉褟械屑 斜邪谢邪薪褋 械褖械 褉邪蟹
        if user_data['balance'] < amount:
            await query.edit_message_text("鉂� 袧械写芯褋褌邪褌芯褔薪芯 褋褉械写褋褌胁")
            del context.user_data[transfer_key]
            await query.answer()
            return
        
        # 袪邪褋褔械褌 泻芯屑懈褋褋懈懈
        commission = int(amount * 0.15)
        received_amount = amount - commission
        
        # 袙褘锌芯谢薪褟械屑 锌械褉械胁芯写
        user_data['balance'] -= amount
        receiver_data = db.get_user(receiver_id)
        receiver_data['balance'] += received_amount
        
        db.update_user(user.id, user_data)
        db.update_user(receiver_id, receiver_data)
        
        # 校写邪谢褟械屑 写邪薪薪褘械 锌械褉械胁芯写邪
        del context.user_data[transfer_key]
        
        # 肖芯褉屑邪褌懈褉褍械屑 褋芯芯斜褖械薪懈械
        user_link = f'<a href="tg://user?id={user.id}">{user.full_name}</a>'
        receiver_link = f'<a href="tg://user?id={receiver_id}">{receiver_name}</a>'
        
        await query.edit_message_text(
            f"鉃★笍 {user_link} 锌械褉械写邪谢(-邪) {format_number(amount)} VsCoin 懈谐褉芯泻褍 {receiver_link}.\n"
            f"馃捀 袣芯屑懈褋褋懈褟: {format_number(commission)} VsCoin\n"
            f"路路路路路路路路路路路路路路路路路路路路路\n"
            f"馃挵 袘邪谢邪薪褋: {format_number(user_data['balance'])} VsCoin",
            parse_mode=ParseMode.HTML
        )
        
        # 校胁械写芯屑谢褟械屑 锌芯谢褍褔邪褌械谢褟
        try:
            receiver_user = await context.bot.get_chat(receiver_id)
            await context.bot.send_message(
                chat_id=receiver_id,
                text=f"馃捀 袙邪屑 锌械褉械胁械谢懈 {format_number(received_amount)} VsCoin 芯褌 {user.full_name}\n"
                     f"馃挵 袙邪褕 斜邪谢邪薪褋: {format_number(receiver_data['balance'])} VsCoin"
            )
        except:
            pass
        
        await query.answer("鉁� 袩械褉械胁芯写 胁褘锌芯谢薪械薪")


async def stats_command(update: Update, context: ContextTypes.DEFAULT_TYPE):
    user = update.effective_user
    user_data = db.get_user(user.id)
    
    if not user_data.get('is_admin', False):
        await update.message.reply_text("鉂� 校 胁邪褋 薪械褌 锌褉邪胁 写谢褟 胁褘锌芯谢薪械薪懈褟 褝褌芯泄 泻芯屑邪薪写褘")
        return
    
    total_users = 0
    active_users = 0
    total_balance = 0
    total_won = 0
    total_lost = 0
    total_bitcoin = 0
    users_with_business = 0
    total_business_balance = 0
    
    for user_id, data in db.data.items():
        if data.get('is_admin', False):
            continue
            
        total_users += 1
        
        if data.get('games_played', 0) > 0:
            active_users += 1
            
        total_balance += data.get('balance', 0)
        total_won += data.get('won_amount', 0)
        total_lost += data.get('lost_amount', 0)
        total_bitcoin += data.get('bitcoin_balance', 0)
        
        if data.get('business'):
            users_with_business += 1
            total_business_balance += data.get('business_balance', 0)
    
    stats_text = (
        "馃搳 <b>小褌邪褌懈褋褌懈泻邪 斜芯褌邪</b>\n\n"
        f"馃懃 <b>袙褋械谐芯 锌芯谢褜蟹芯胁邪褌械谢械泄:</b> {total_users}\n"
        f"馃幃 <b>袗泻褌懈胁薪褘褏 锌芯谢褜蟹芯胁邪褌械谢械泄:</b> {active_users}\n"
        f"馃挵 <b>袨斜褖懈泄 斜邪谢邪薪褋 Vscoin:</b> {format_number(total_balance)}\n"
        f"馃獧 <b>袨斜褖懈泄 斜邪谢邪薪褋 Bitcoin:</b> {total_bitcoin}\n"
        f"馃弳 <b>袙褋械谐芯 胁褘懈谐褉邪薪芯:</b> {format_number(total_won)}\n"
        f"馃搲 <b>袙褋械谐芯 锌褉芯懈谐褉邪薪芯:</b> {format_number(total_lost)}\n"
        f"馃彚 <b>袩芯谢褜蟹芯胁邪褌械谢械泄 褋 斜懈蟹薪械褋芯屑:</b> {users_with_business}\n"
        f"馃捈 <b>袘邪谢邪薪褋 斜懈蟹薪械褋芯胁:</b> {format_number(total_business_balance)}\n"
        f"馃搱 <b>袨斜褖懈泄 芯斜芯褉芯褌:</b> {format_number(total_won + total_lost)}\n\n"
        f"<i>小褌邪褌懈褋褌懈泻邪 褋芯斜褉邪薪邪 薪邪 {datetime.datetime.now().strftime('%d.%m.%Y %H:%M')}</i>"
    )
    
    await update.message.reply_text(stats_text, parse_mode=ParseMode.HTML)

async def promo_command(update: Update, context: ContextTypes.DEFAULT_TYPE):
    user = update.effective_user
    user_data = db.get_user(user.id)
    
    if len(context.args) < 1:
        await update.message.reply_text("袠褋锌芯谢褜蟹芯胁邪薪懈械: '锌褉芯屑芯 [泻芯写]'")
        return
    
    code = context.args[0].upper()
    amount = db.use_promocode(code, user.id)
    
    if amount > 0:
        user_data['balance'] += amount
        db.update_user(user.id, user_data)
        
        await update.message.reply_text(
            f"馃帀 袩褉芯屑芯泻芯写 邪泻褌懈胁懈褉芯胁邪薪!\n"
            f"馃挵 袙褘 锌芯谢褍褔懈谢懈: {format_number(amount)} Vscoin\n"
            f"馃挵 孝械锌械褉褜 胁邪褕 斜邪谢邪薪褋: {format_number(user_data['balance'])} Vscoin"
        )
    else:
        await update.message.reply_text("鉂� 袧械胁械褉薪褘泄 懈谢懈 褍卸械 懈褋锌芯谢褜蟹芯胁邪薪薪褘泄 锌褉芯屑芯泻芯写")

async def earn_command(update: Update, context: ContextTypes.DEFAULT_TYPE):
    user = update.effective_user
    user_data = db.get_user(user.id)
    
    if not db.advertisements:
        await update.message.reply_text("袧邪 写邪薪薪褘泄 屑芯屑械薪褌 薪械褌 写芯褋褌褍锌薪褘褏 蟹邪写邪薪懈泄 写谢褟 蟹邪褉邪斜芯褌泻邪 斜懈褌泻芯懈薪芯胁.")
        return
    
    tasks_text = "<b>馃獧 袟写械褋褜 胁褘 屑芯卸械褌械 蟹邪褉邪斜芯褌邪褌褜 斜懈褌泻芯懈薪</b>\n\n"
    tasks_text += "鈩癸笍袧懈卸械 蟹邪写邪薪懈褟 泻芯褌芯褉褘屑懈 胁褘 屑芯卸械褌械 蟹邪褉邪斜芯褌邪褌褜 斜懈褌泻芯懈薪馃獧 懈 芯斜屑械薪褟褌褜 械谐芯 薪邪 Vscoin\n\n"
    
    keyboard = []
    for task_id, task in db.advertisements.items():
        if task_id in user_data.get('completed_advertisements', []):
            tasks_text += f"鉁� {task['channel']} - {task['bitcoin_reward']} 斜懈褌泻芯懈薪芯胁 (胁褘锌芯谢薪械薪芯)\n"
        else:
            tasks_text += f"馃敇 {task['channel']} - {task['bitcoin_reward']} 斜懈褌泻芯懈薪芯胁\n"
            keyboard.append([InlineKeyboardButton(f"袩芯写锌懈褋邪褌褜褋褟 薪邪 {task['channel']}", callback_data=f"earn_{task_id}")])
    
    reply_markup = InlineKeyboardMarkup(keyboard) if keyboard else None
    
    await update.message.reply_text(tasks_text, parse_mode=ParseMode.HTML, reply_markup=reply_markup)

async def earn_callback(update: Update, context: ContextTypes.DEFAULT_TYPE):
    query = update.callback_query
    user = query.from_user
    user_data = db.get_user(user.id)
    
    task_id = query.data.split('_')[1]
    
    if task_id not in db.advertisements:
        await query.answer("袟邪写邪薪懈械 斜芯谢褜褕械 薪械 写芯褋褌褍锌薪芯")
        return
    
    if task_id in user_data.get('completed_advertisements', []):
        await query.answer("袙褘 褍卸械 胁褘锌芯谢薪懈谢懈 褝褌芯 蟹邪写邪薪懈械")
        return
    
    task = db.advertisements[task_id]
    
    keyboard = [[InlineKeyboardButton("鉁� 袩褉芯胁械褉懈褌褜 锌芯写锌懈褋泻褍", callback_data=f"check_sub_{task_id}")]]
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    await query.edit_message_text(
        f"袟邪写邪薪懈械: 袩芯写锌懈褋邪褌褜褋褟 薪邪 {task['channel']}\n\n"
        f"袧邪谐褉邪写邪: {task['bitcoin_reward']} 斜懈褌泻芯懈薪芯胁\n\n"
        f"袩芯褋谢械 锌芯写锌懈褋泻懈 薪邪卸屑懈褌械 泻薪芯锌泻褍 '袩褉芯胁械褉懈褌褜 锌芯写锌懈褋泻褍'",
        reply_markup=reply_markup
    )

async def check_sub_callback(update: Update, context: ContextTypes.DEFAULT_TYPE):
    query = update.callback_query
    user = query.from_user
    user_data = db.get_user(user.id)
    
    task_id = query.data.split('_')[2]
    
    if task_id not in db.advertisements:
        await query.answer("袟邪写邪薪懈械 斜芯谢褜褕械 薪械 写芯褋褌褍锌薪芯")
        return
    
    if task_id in user_data.get('completed_advertisements', []):
        await query.answer("袙褘 褍卸械 胁褘锌芯谢薪懈谢懈 褝褌芯 蟹邪写邪薪懈械")
        return
    
    task = db.advertisements[task_id]
    reward = task['bitcoin_reward']
    
    user_data['bitcoin_balance'] = user_data.get('bitcoin_balance', 0) + reward
    
    if 'completed_advertisements' not in user_data:
        user_data['completed_advertisements'] = []
    user_data['completed_advertisements'].append(task_id)
    
    db.update_user(user.id, user_data)
    
    await query.edit_message_text(
        f"鉁� 袙褘 褍褋锌械褕薪芯 胁褘锌芯谢薪懈谢懈 蟹邪写邪薪懈械!\n"
        f"袙邪屑 薪邪褔懈褋谢械薪芯: {reward} 斜懈褌泻芯懈薪芯胁馃獧\n\n"
        f"孝械锌械褉褜 胁褘 屑芯卸械褌械 芯斜屑械薪褟褌褜 懈褏 胁 P2P 芯斜屑械薪薪懈泻械 薪邪 Vscoin."
    )

async def exchange_command(update: Update, context: ContextTypes.DEFAULT_TYPE):
    keyboard = [[InlineKeyboardButton("馃捀 袩褉芯写邪褌褜", callback_data="exchange_sell")]]
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    await update.message.reply_text(
        "P2P 袨袘袦袝袧袧袠袣\n\n"
        "鈩癸笍 袟写械褋褜 胁褘 屑芯卸械褌械 芯斜屑械薪褟褌褜 斜懈褌泻芯懈薪 馃獧 薪邪 Vscoin 馃捀",
        reply_markup=reply_markup
    )

async def exchange_callback(update: Update, context: ContextTypes.DEFAULT_TYPE):
    query = update.callback_query
    user = query.from_user
    user_data = db.get_user(user.id)
    
    if query.data == "exchange_sell":
        bitcoin_balance = user_data.get('bitcoin_balance', 0)
        bitcoin_rate = db.settings.get('bitcoin_rate', 500)
        bitcoin_percentage = db.settings.get('bitcoin_rate_percentage', 0)
        
        keyboard = []
        if bitcoin_balance >= 1:
            keyboard.append([InlineKeyboardButton("1 袘懈褌泻芯懈薪", callback_data="exchange_sell_1")])
        
        if bitcoin_balance > 1:
            keyboard.append([InlineKeyboardButton("袦邪泻褋懈屑褍屑", callback_data="exchange_sell_max")])
        
        keyboard.append([InlineKeyboardButton("袧邪蟹邪写", callback_data="exchange_back")])
        
        reply_markup = InlineKeyboardMarkup(keyboard)
        
        await query.edit_message_text(
            "馃捀袩褉芯写邪褌褜 斜懈褌泻芯懈薪馃捀\n\n"
            f"鈩癸笍 袟写械褋褜 胁褘 屑芯卸械褌械 锌褉芯写邪褌褜 斜懈褌泻芯懈薪 斜芯褌褍\n"
            f"袨褎.袣褍褉褋: 1 袘懈褌泻芯懈薪馃獧 = {bitcoin_rate} Vscoin馃捀 鈥� {bitcoin_percentage}%\n\n"
            f"袙邪褕 斜邪谢邪薪褋: {bitcoin_balance} 斜懈褌泻芯懈薪芯胁",
            reply_markup=reply_markup
        )
    
    elif query.data == "exchange_sell_1":
        await process_exchange(query, user_data, 1)
    
    elif query.data == "exchange_sell_max":
        bitcoin_balance = user_data.get('bitcoin_balance', 0)
        await process_exchange(query, user_data, bitcoin_balance)
    
    elif query.data == "exchange_back":
        keyboard = [[InlineKeyboardButton("馃捀 袩褉芯写邪褌褜", callback_data="exchange_sell")]]
        reply_markup = InlineKeyboardMarkup(keyboard)
        
        await query.edit_message_text(
            "P2P 袨袘袦袝袧袧袠袣\n\n"
            "鈩癸笍 袟写械褋褜 胁褘 屑芯卸械褌械 芯斜屑械薪褟褌褜 斜懈褌泻芯懈薪 馃獧 薪邪 Vscoin 馃捀",
            reply_markup=reply_markup
        )
    
    elif query.data.startswith("exchange_confirm_"):
        amount = int(query.data.split('_')[2])
        await confirm_exchange(query, user_data, amount)
    
    elif query.data.startswith("exchange_cancel_"):
        await cancel_exchange(query)
    
    await query.answer()

async def process_exchange(query, user_data, amount):
    bitcoin_rate = db.settings.get('bitcoin_rate', 500)
    total_vscoin = amount * bitcoin_rate
    
    keyboard = [[
        InlineKeyboardButton("鉁� 袛邪", callback_data=f"exchange_confirm_{amount}"),
        InlineKeyboardButton("鉂� 袨褌屑械薪懈褌褜", callback_data=f"exchange_cancel_{amount}")
    ]]
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    await query.edit_message_text(
        f"馃捀 袩芯写褌胁械褉卸写械薪懈械 锌褉芯写邪卸懈\n\n"
        f"袙褘 褏芯褌懈褌械 锌褉芯写邪褌褜 {amount} 斜懈褌泻芯懈薪芯胁馃獧\n"
        f"袟邪 {total_vscoin} Vscoin馃捀\n\n"
        f"袩芯写褌胁械褉写懈褌械 写械泄褋褌胁懈械:",
        reply_markup=reply_markup
    )

async def confirm_exchange(query, user_data, amount):
    user = query.from_user
    bitcoin_rate = db.settings.get('bitcoin_rate', 500)
    total_vscoin = amount * bitcoin_rate
    
    if user_data.get('bitcoin_balance', 0) < amount:
        await query.edit_message_text("鉂� 袧械写芯褋褌邪褌芯褔薪芯 斜懈褌泻芯懈薪芯胁 写谢褟 芯斜屑械薪邪")
        return
    
    user_data['bitcoin_balance'] -= amount
    user_data['balance'] += total_vscoin
    
    db.update_user(user.id, user_data)
    
    await query.edit_message_text(
        f"鉁� 袨斜屑械薪 褍褋锌械褕薪芯 蟹邪胁械褉褕械薪!\n\n"
        f"袙褘 锌褉芯写邪谢懈 {amount} 斜懈褌泻芯懈薪芯胁馃獧\n"
        f"袩芯谢褍褔械薪芯: {total_vscoin} Vscoin馃捀\n\n"
        f"袧芯胁褘泄 斜邪谢邪薪褋: {user_data['balance']} Vscoin馃捀"
    )

async def cancel_exchange(query):
    keyboard = [[InlineKeyboardButton("馃捀 袩褉芯写邪褌褜", callback_data="exchange_sell")]]
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    await query.edit_message_text(
        "P2P 袨袘袦袝袧袧袠袣\n\n"
        "鈩癸笍 袟写械褋褜 胁褘 屑芯卸械褌械 芯斜屑械薪褟褌褜 斜懈褌泻芯懈薪 馃獧 薪邪 Vscoin 馃捀",
        reply_markup=reply_markup
    )

async def kurs_command(update: Update, context: ContextTypes.DEFAULT_TYPE):
    user = update.effective_user
    user_data = db.get_user(user.id)
    
    if not user_data.get('is_admin', False):
        await update.message.reply_text("鉂� 校 胁邪褋 薪械褌 锌褉邪胁 写谢褟 胁褘锌芯谢薪械薪懈褟 褝褌芯泄 泻芯屑邪薪写褘")
        return
    
    if len(context.args) < 1:
        await update.message.reply_text("袠褋锌芯谢褜蟹芯胁邪薪懈械: /kurs [薪芯胁褘泄 泻褍褉褋]")
        return
    
    try:
        new_rate = int(context.args[0])
        if new_rate <= 0:
            await update.message.reply_text("袣褍褉褋 写芯谢卸械薪 斜褘褌褜 锌芯谢芯卸懈褌械谢褜薪褘屑 褔懈褋谢芯屑")
            return
        
        old_rate = db.settings.get('bitcoin_rate', 500)
        percentage_change = ((new_rate - old_rate) / old_rate) * 100
        
        db.settings['bitcoin_rate'] = new_rate
        db.settings['bitcoin_rate_percentage'] = percentage_change
        db.save()
        
        await update.message.reply_text(
            f"鉁� 袣褍褉褋 斜懈褌泻芯懈薪邪 芯斜薪芯胁谢械薪!\n"
            f"袧芯胁褘泄 泻褍褉褋: 1 袘懈褌泻芯懈薪馃獧 = {new_rate} Vscoin馃捀 鈥� {percentage_change:.1f}%"
        )
    except ValueError:
        await update.message.reply_text("袣褍褉褋 写芯谢卸械薪 斜褘褌褜 褔懈褋谢芯屑")

async def advertisement_command(update: Update, context: ContextTypes.DEFAULT_TYPE):
    user = update.effective_user
    user_data = db.get_user(user.id)
    
    if not user_data.get('is_admin', False):
        await update.message.reply_text("鉂� 校 胁邪褋 薪械褌 锌褉邪胁 写谢褟 胁褘锌芯谢薪械薪懈褟 褝褌芯泄 泻芯屑邪薪写褘")
        return
    
    if len(context.args) < 2:
        await update.message.reply_text("袠褋锌芯谢褜蟹芯胁邪薪懈械: /advertisement [泻邪薪邪谢] [泻芯谢懈褔械褋褌胁芯 斜懈褌泻芯懈薪芯胁]")
        return
    
    channel = context.args[0]
    
    try:
        bitcoin_reward = int(context.args[1])
        if bitcoin_reward <= 0:
            await update.message.reply_text("袣芯谢懈褔械褋褌胁芯 斜懈褌泻芯懈薪芯胁 写芯谢卸薪芯 斜褘褌褜 锌芯谢芯卸懈褌械谢褜薪褘屑 褔懈褋谢芯屑")
            return
    except ValueError:
        await update.message.reply_text("袣芯谢懈褔械褋褌胁芯 斜懈褌泻芯懈薪芯胁 写芯谢卸薪芯 斜褘褌褜 褔懈褋谢芯屑")
        return
    
    task_id = str(int(time.time()))
    
    db.advertisements[task_id] = {
        'channel': channel,
        'bitcoin_reward': bitcoin_reward
    }
    db.save()
    
    await update.message.reply_text(
        f"鉁� 袪械泻谢邪屑薪芯械 蟹邪写邪薪懈械 褋芯蟹写邪薪芯!\n\n"
        f"袣邪薪邪谢: {channel}\n"
        f"袧邪谐褉邪写邪: {bitcoin_reward} 斜懈褌泻芯懈薪芯胁馃獧"
    )

async def remove_ad_command(update: Update, context: ContextTypes.DEFAULT_TYPE):
    user = update.effective_user
    user_data = db.get_user(user.id)
    
    if not user_data.get('is_admin', False):
        await update.message.reply_text("鉂� 校 胁邪褋 薪械褌 锌褉邪胁 写谢褟 胁褘锌芯谢薪械薪懈褟 褝褌芯泄 泻芯屑邪薪写褘")
        return
    
    if not db.advertisements:
        await update.message.reply_text("鉂� 袧械褌 邪泻褌懈胁薪褘褏 褉械泻谢邪屑薪褘褏 蟹邪写邪薪懈泄")
        return
    
    text = "馃搵 小锌懈褋芯泻 褉械泻谢邪屑薪褘褏 蟹邪写邪薪懈泄:\n\n"
    keyboard = []
    
    for task_id, task in db.advertisements.items():
        text += f"ID: {task_id} - {task['channel']} - {task['bitcoin_reward']} 斜懈褌泻芯懈薪芯胁\n"
        keyboard.append([InlineKeyboardButton(f"校写邪谢懈褌褜 {task['channel']}", callback_data=f"removead_{task_id}")])
    
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    await update.message.reply_text(text, reply_markup=reply_markup)

async def remove_ad_callback(update: Update, context: ContextTypes.DEFAULT_TYPE):
    query = update.callback_query
    user = query.from_user
    user_data = db.get_user(user.id)
    
    if not user_data.get('is_admin', False):
        await query.answer("鉂� 校 胁邪褋 薪械褌 锌褉邪胁 写谢褟 胁褘锌芯谢薪械薪懈褟 褝褌芯泄 泻芯屑邪薪写褘")
        return
    
    task_id = query.data.split('_')[1]
    
    if task_id in db.advertisements:
        del db.advertisements[task_id]
        db.save()
        await query.edit_message_text(f"鉁� 袪械泻谢邪屑薪芯械 蟹邪写邪薪懈械 {task_id} 褍写邪谢械薪芯!")
    else:
        await query.answer("鉂� 袟邪写邪薪懈械 薪械 薪邪泄写械薪芯")
# 袟袛袝小鞋 袟袗袣袗袧效袠袙袗袝孝小携 肖校袧袣笑袠携 remove_ad_callback

# 袗 协孝袗 肖校袧袣笑袠携 袛袨袥袞袧袗 袘蝎孝鞋 袨孝袛袝袥鞋袧袨, 袧袝 袙袧校孝袪袠 remove_ad_callback!
async def business_command(update: Update, context: ContextTypes.DEFAULT_TYPE):
    user = update.effective_user
    user_data = db.get_user(user.id)
    
    if user_data.get('business'):
        await update.message.reply_text("校 胁邪褋 褍卸械 械褋褌褜 斜懈蟹薪械褋.")
        return
    
    business_list = "袛芯褋褌褍锌薪褘械 斜懈蟹薪械褋褘:\n\n"
    for biz_type, business in BUSINESSES.items():
        business_list += f"{business['emoji']} {business['name']} - {format_number(business['price'])} Vscoin\n"
    
    business_list += "\n效褌芯斜褘 泻褍锌懈褌褜 斜懈蟹薪械褋, 懈褋锌芯谢褜蟹褍泄褌械 泻芯屑邪薪写褍: /buy_business [薪邪蟹胁邪薪懈械]"
    await update.message.reply_text(business_list)

async def buy_business_command(update: Update, context: ContextTypes.DEFAULT_TYPE):
    user = update.effective_user
    user_data = db.get_user(user.id)
    
    if user_data.get('business'):
        await update.message.reply_text("校 胁邪褋 褍卸械 械褋褌褜 斜懈蟹薪械褋.")
        return
    
    if len(context.args) < 1:
        await update.message.reply_text("袠褋锌芯谢褜蟹芯胁邪薪懈械: /buy_business [薪邪蟹胁邪薪懈械]")
        return
    
    business_name = " ".join(context.args).lower()
    business_type = None
    
    for biz_type, business in BUSINESSES.items():
        if business['name'].lower() == business_name:
            business_type = biz_type
            break
    
    if not business_type:
        await update.message.reply_text("袘懈蟹薪械褋 薪械 薪邪泄写械薪.")
        return
    
    business = BUSINESSES[business_type]
    
    if user_data['balance'] < business['price']:
        await update.message.reply_text("袧械写芯褋褌邪褌芯褔薪芯 褋褉械写褋褌胁.")
        return
    
    user_data['balance'] -= business['price']
    user_data['business'] = business_type
    user_data['business_balance'] = 0
    user_data['business_last_updated'] = datetime.datetime.now().isoformat()
    
    db.update_user(user.id, user_data)
    
    await update.message.reply_text(
        f"鉁� 袙褘 泻褍锌懈谢懈 斜懈蟹薪械褋 {business['name']}!\n"
        f"小锌懈褋邪薪芯: {format_number(business['price'])} Vscoin\n"
        f"袧芯胁褘泄 斜邪谢邪薪褋: {format_number(user_data['balance'])} Vscoin"
    )
async def business_management_command(update: Update, context: ContextTypes.DEFAULT_TYPE):
    user = update.effective_user
    user_data = db.get_user(user.id)
    
    if not user_data.get('business'):
        await update.message.reply_text("鉂� 校 胁邪褋 薪械褌 斜懈蟹薪械褋邪. 袣褍锌懈褌械 斜懈蟹薪械褋 褔械褉械蟹 泻芯屑邪薪写褍 '斜懈蟹薪械褋'")
        return
    
    business_type = user_data['business']
    business = BUSINESSES.get(business_type, {})
    
    if user_data.get('business_last_updated'):
        last_updated = datetime.datetime.fromisoformat(user_data['business_last_updated'])
        time_diff = datetime.datetime.now() - last_updated
        hours_passed = time_diff.total_seconds() / 3600
        
        profit = int(hours_passed * business['hourly_profit'])
        user_data['business_balance'] += profit
        user_data['business_last_updated'] = datetime.datetime.now().isoformat()
        db.update_user(user.id, user_data)
    
    keyboard = [
        [InlineKeyboardButton("馃挼 小薪褟褌褜 写械薪褜谐懈", callback_data="biz_withdraw")],
        [InlineKeyboardButton("馃挵 袩褉芯写邪褌褜 斜懈蟹薪械褋", callback_data="biz_sell")],
        [InlineKeyboardButton("鉂� 袟邪泻褉褘褌褜", callback_data="biz_close")]
    ]
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    await update.message.reply_text(
        f"馃彚 <b>校锌褉邪胁谢械薪懈械 斜懈蟹薪械褋芯屑</b>\n\n"
        f"鈩癸笍 袙褘 锌芯锌邪谢懈 胁 屑械薪褞 斜懈蟹薪械褋邪 蟹写械褋褜 胁褘 屑芯卸械褌械 褋薪褟褌褜 胁邪褕 写芯褏芯写 斜懈蟹薪械褋邪, 懈谢懈 锌褉芯写邪褌褜 械谐芯 蟹邪 锌芯谢芯胁懈薪褍 械谐芯 褋褌芯懈屑芯褋褌懈\n\n"
        f"馃搳 <b>袘懈蟹薪械褋:</b> {business['emoji']} {business['name']}\n"
        f"馃挵 <b>袘邪谢邪薪褋 斜懈蟹薪械褋邪:</b> {format_number(user_data['business_balance'])} Vscoin\n"
        f"馃搱 <b>袩褉懈斜褘谢褜 胁 褔邪褋:</b> {format_number(business['hourly_profit'])} Vscoin\n"
        f"馃搮 <b>袩褉懈斜褘谢褜 胁 写械薪褜:</b> {format_number(business['daily_profit'])} Vscoin\n\n"
        f"袙褘斜械褉懈褌械 写械泄褋褌胁懈械:",
        parse_mode=ParseMode.HTML,
        reply_markup=reply_markup
    )

async def biz_management_callback(update: Update, context: ContextTypes.DEFAULT_TYPE):
    query = update.callback_query
    user = query.from_user
    user_data = db.get_user(user.id)
    
    if not user_data.get('business'):
        await query.answer("鉂� 校 胁邪褋 薪械褌 斜懈蟹薪械褋邪")
        return
    
    business_type = user_data['business']
    business = BUSINESSES.get(business_type, {})
    
    if query.data == "biz_close":
        await query.message.delete()
        await query.answer()
        return
    
    if query.data == "biz_withdraw":
        if user_data['business_balance'] <= 0:
            await query.answer("鉂� 袧邪 斜邪谢邪薪褋械 斜懈蟹薪械褋邪 薪械褌 写械薪械谐")
            return
        
        context.user_data['awaiting_business_withdraw'] = True
        context.user_data['withdraw_user_id'] = user.id
        
        await query.edit_message_text(
            f"馃挼 <b>小薪褟褌懈械 写械薪械谐 褋 斜懈蟹薪械褋邪</b>\n\n"
            f"馃挵 <b>袛芯褋褌褍锌薪芯:</b> {format_number(user_data['business_balance'])} Vscoin\n\n"
            f"袙胁械写懈褌械 褋褍屑屑褍 写谢褟 褋薪褟褌懈褟 (懈谢懈 '胁褋械'):",
            parse_mode=ParseMode.HTML
        )
        await query.answer()
        return
    
    if query.data == "biz_sell":
        sell_price = business['price'] // 2
        total_amount = sell_price + user_data['business_balance']
        
        keyboard = [
            [InlineKeyboardButton("鉁� 袛邪, 锌褉芯写邪褌褜", callback_data="biz_sell_confirm")],
            [InlineKeyboardButton("鉂� 袧械褌, 芯褌屑械薪邪", callback_data="biz_back")]
        ]
        reply_markup = InlineKeyboardMarkup(keyboard)
        
        await query.edit_message_text(
            f"馃挵 <b>袩褉芯写邪卸邪 斜懈蟹薪械褋邪</b>\n\n"
            f"馃搳 <b>袘懈蟹薪械褋:</b> {business['emoji']} {business['name']}\n"
            f"馃挼 <b>小褌芯懈屑芯褋褌褜 锌褉芯写邪卸懈:</b> {format_number(sell_price)} Vscoin (50% 芯褌 褋褌芯懈屑芯褋褌懈)\n"
            f"馃挵 <b>袘邪谢邪薪褋 斜懈蟹薪械褋邪:</b> {format_number(user_data['business_balance'])} Vscoin\n"
            f"馃彟 <b>袠褌芯谐芯 锌芯谢褍褔懈褌械:</b> {format_number(total_amount)} Vscoin\n\n"
            f"袙褘 褍胁械褉械薪褘, 褔褌芯 褏芯褌懈褌械 锌褉芯写邪褌褜 斜懈蟹薪械褋?",
            parse_mode=ParseMode.HTML,
            reply_markup=reply_markup
        )
        await query.answer()
        return
    
    if query.data == "biz_sell_confirm":
        sell_price = business['price'] // 2
        total_amount = sell_price + user_data['business_balance']
        
        user_data['balance'] += total_amount
        user_data['business'] = None
        user_data['business_balance'] = 0
        user_data['business_last_updated'] = None
        
        db.update_user(user.id, user_data)
        
        await query.edit_message_text(
            f"鉁� <b>袘懈蟹薪械褋 锌褉芯写邪薪</b>\n\n"
            f"馃搳 <b>袩褉芯写邪薪 斜懈蟹薪械褋:</b> {business['emoji']} {business['name']}\n"
            f"馃挼 <b>袩芯谢褍褔械薪芯:</b> {format_number(total_amount)} Vscoin\n"
            f"馃彟 <b>袙邪褕 斜邪谢邪薪褋:</b> {format_number(user_data['balance'])} Vscoin\n\n"
            f"袙褘 屑芯卸械褌械 泻褍锌懈褌褜 薪芯胁褘泄 斜懈蟹薪械褋 褔械褉械蟹 泻芯屑邪薪写褍 '斜懈蟹薪械褋'",
            parse_mode=ParseMode.HTML
        )
        await query.answer()
        return
    
    if query.data == "biz_back":
        fake_update = Update(update.update_id, message=query.message)
        await business_management_command(fake_update, context)
        await query.answer()
        return
    
    await query.answer()

async def handle_business_withdraw(update: Update, context: ContextTypes.DEFAULT_TYPE):
    user = update.effective_user
    
    if not context.user_data.get('awaiting_business_withdraw', False) or context.user_data.get('withdraw_user_id') != user.id:
        return
    
    user_data = db.get_user(user.id)
    
    if not user_data.get('business'):
        await update.message.reply_text("鉂� 校 胁邪褋 薪械褌 斜懈蟹薪械褋邪")
        context.user_data['awaiting_business_withdraw'] = False
        return
    
    text = update.message.text.lower()
    
    if text == '胁褋械' or text == 'all':
        amount = user_data['business_balance']
    else:
        try:
            amount = parse_bet(text)
        except:
            await update.message.reply_text("袧械胁械褉薪褘泄 褎芯褉屑邪褌 褋褍屑屑褘")
            return
    
    if amount <= 0:
        await update.message.reply_text("小褍屑屑邪 写芯谢卸薪邪 斜褘褌褜 锌芯谢芯卸懈褌械谢褜薪芯泄")
        return
    
    if amount > user_data['business_balance']:
        await update.message.reply_text("鉂� 袧械写芯褋褌邪褌芯褔薪芯 褋褉械写褋褌胁 薪邪 斜邪谢邪薪褋械 斜懈蟹薪械褋邪")
        return
    
    user_data['business_balance'] -= amount
    user_data['balance'] += amount
    db.update_user(user.id, user_data)
    
    await update.message.reply_text(
        f"鉁� <b>校褋锌械褕薪芯械 褋薪褟褌懈械</b>\n\n"
        f"馃挼 <b>小薪褟褌芯:</b> {format_number(amount)} Vscoin\n"
        f"馃挵 <b>袘邪谢邪薪褋 斜懈蟹薪械褋邪:</b> {format_number(user_data['business_balance'])} Vscoin\n"
        f"馃彟 <b>袙邪褕 斜邪谢邪薪褋:</b> {format_number(user_data['balance'])} Vscoin",
        parse_mode=ParseMode.HTML
    )
    
    context.user_data['awaiting_business_withdraw'] = False

# 袘邪薪泻芯胁褋泻邪褟 褋懈褋褌械屑邪
async def bank_command(update: Update, context: ContextTypes.DEFAULT_TYPE):
    keyboard = [
        [InlineKeyboardButton("馃挸 袛械锌芯蟹懈褌", callback_data="bank_deposit")],
        [InlineKeyboardButton("馃挷 袙蟹褟褌褜 泻褉械写懈褌", callback_data="bank_credit")]
    ]
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    await update.message.reply_text(
        "馃彟 <b>袘邪薪泻芯胁褋泻邪褟 褋懈褋褌械屑邪</b>\n\n"
        "鈩癸笍 袟写械褋褜 胁褘 屑芯卸械褌械 锌芯谢芯卸懈褌褜 写械薪褜谐懈 锌芯写 锌褉芯褑械薪褌 懈谢懈 胁蟹褟褌褜 泻褉械写懈褌 薪邪 薪械泻芯褌芯褉褘泄 褋褉芯泻.",
        parse_mode=ParseMode.HTML,
        reply_markup=reply_markup
    )

async def credit_command(update: Update, context: ContextTypes.DEFAULT_TYPE):
    user = update.effective_user
    user_data = db.get_user(user.id)
    
    active_credit = None
    for credit in user_data.get('credits', []):
        if credit.get('status') == 'approved':
            active_credit = credit
            break
    
    if not active_credit:
        await update.message.reply_text("鉂� 校 胁邪褋 薪械褌 邪泻褌懈胁薪褘褏 泻褉械写懈褌芯胁")
        return
    
    amount_to_return = int(active_credit['amount'] * (1 + CREDIT_INTEREST/100))
    
    if user_data['balance'] < amount_to_return:
        await update.message.reply_text("鉂� 袧械写芯褋褌邪褌芯褔薪芯 褋褉械写褋褌胁 写谢褟 锌芯谐邪褕械薪懈褟 泻褉械写懈褌邪")
        return
    
    user_data['balance'] -= amount_to_return
    active_credit['status'] = 'paid'
    
    db.update_user(user.id, user_data)
    await update.message.reply_text(
        f"鉁� 袣褉械写懈褌 褍褋锌械褕薪芯 锌芯谐邪褕械薪!\n"
        f"馃捀 小褍屑屑邪 锌芯谐邪褕械薪懈褟: {format_number(amount_to_return)} Vscoin\n"
        f"馃挵 袙邪褕 斜邪谢邪薪褋: {format_number(user_data['balance'])} Vscoin"
    )

async def bank_callback(update: Update, context: ContextTypes.DEFAULT_TYPE):
    query = update.callback_query
    data = query.data
    
    if data == "bank_deposit":
        await deposit_menu(query)
    elif data == "bank_credit":
        await credit_menu(query)
    elif data == "bank_back":
        keyboard = [
            [InlineKeyboardButton("馃挸 袛械锌芯蟹懈褌", callback_data="bank_deposit")],
            [InlineKeyboardButton("馃挷 袙蟹褟褌褜 泻褉械写懈褌", callback_data="bank_credit")]
        ]
        reply_markup = InlineKeyboardMarkup(keyboard)
        
        await query.edit_message_text(
            "馃彟 <b>袘邪薪泻芯胁褋泻邪褟 褋懈褋褌械屑邪</b>\n\n"
            "鈩癸笍 袟写械褋褜 胁褘 屑芯卸械褌械 锌芯谢芯卸懈褌褜 写械薪褜谐懈 锌芯写 锌褉芯褑械薪褌 懈谢懈 胁蟹褟褌褜 泻褉械写懈褌 薪邪 薪械泻芯褌芯褉褘泄 褋褉芯泻.",
            parse_mode=ParseMode.HTML,
            reply_markup=reply_markup
        )
    
    await query.answer()

async def deposit_menu(query):
    user = query.from_user
    user_data = db.get_user(user.id)
    
    has_deposits = len(user_data.get('deposits', [])) > 0
    
    keyboard = []
    if has_deposits:
        keyboard.append([InlineKeyboardButton("馃挼 小薪褟褌褜 褋 写械锌芯蟹懈褌邪", callback_data="deposit_withdraw_menu")])
    keyboard.append([InlineKeyboardButton("馃捀 小芯蟹写邪褌褜 写械锌芯蟹懈褌", callback_data="deposit_create")])
    keyboard.append([InlineKeyboardButton("鉂� 袨褌屑械薪懈褌褜", callback_data="bank_back")])
    
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    text = "<b>馃挸 袦械薪褞 写械锌芯蟹懈褌芯胁</b>\n\n"
    if has_deposits:
        text += "<b>袙邪褕懈 邪泻褌懈胁薪褘械 写械锌芯蟹懈褌褘:</b>\n"
        for i, deposit in enumerate(user_data['deposits']):
            type_name = "袨褌泻褉褘褌褘泄" if deposit['type'] == 'open' else "袟邪泻褉褘褌褘泄"
            text += f"{i+1}. {format_number(deposit['amount'])} Vscoin - {deposit['term']} 写薪械泄 ({type_name})\n"
    else:
        text += "校 胁邪褋 锌芯泻邪 薪械褌 写械锌芯蟹懈褌芯胁.\n"
    
    text += "\n袙褘斜械褉懈褌械 写械泄褋褌胁懈械:"
    
    await query.edit_message_text(text, parse_mode=ParseMode.HTML, reply_markup=reply_markup)

async def deposit_callback(update: Update, context: ContextTypes.DEFAULT_TYPE):
    query = update.callback_query
    user = query.from_user
    data = query.data
    
    try:
        if data == "bank_deposit":
            await deposit_menu(query)
        
        elif data == "deposit_create":
            context.user_data['awaiting_deposit_amount'] = True
            context.user_data['deposit_user_id'] = user.id
            await query.edit_message_text(
                "馃捀 <b>袧邪锌懈褕懈褌械 褋褍屑屑褍 泻芯褌芯褉褍褞 褏芯褌懈褌械 锌芯谢芯卸懈褌褜 锌芯写 锌褉芯褑械薪褌褘</b>",
                parse_mode=ParseMode.HTML
            )
        
        elif data.startswith("deposit_term_"):
            term_type = data.split('_')[2]
            
            if 'deposit_amount' not in context.user_data:
                await query.answer("鉂� 小薪邪褔邪谢邪 褍泻邪卸懈褌械 褋褍屑屑褍 写械锌芯蟹懈褌邪")
                return
                
            context.user_data['deposit_term'] = term_type
            
            keyboard = [
                [InlineKeyboardButton("馃敁 袨褌泻褉褘褌褘泄 (屑芯卸薪芯 褋薪褟褌褜 胁 谢褞斜芯泄 屑芯屑械薪褌)", callback_data=f"deposit_type_{term_type}_open")],
                [InlineKeyboardButton("馃敀 袟邪泻褉褘褌褘泄 (斜芯谢褜褕懈泄 锌褉芯褑械薪褌, 褋薪褟褌褜 褌芯谢褜泻芯 锌芯褋谢械 褋褉芯泻邪)", callback_data=f"deposit_type_{term_type}_closed")],
                [InlineKeyboardButton("鉂� 袨褌屑械薪懈褌褜", callback_data="bank_back")]
            ]
            reply_markup = InlineKeyboardMarkup(keyboard)
            
            await query.edit_message_text(
                f"馃捀 <b>袙褘斜械褉懈褌械 褌懈锌 写械锌芯蟹懈褌邪 写谢褟 {term_type.replace('_', ' ')}:</b>\n\n"
                f"馃敁 <b>袨褌泻褉褘褌褘泄</b> - 屑芯卸薪芯 褋薪褟褌褜 胁 谢褞斜芯泄 屑芯屑械薪褌, 薪芯 屑械薪褜褕懈泄 锌褉芯褑械薪褌\n"
                f"馃敀 <b>袟邪泻褉褘褌褘泄</b> - 斜芯谢褜褕懈泄 锌褉芯褑械薪褌, 薪芯 褋薪褟褌褜 褌芯谢褜泻芯 锌芯褋谢械 褋褉芯泻邪",
                parse_mode=ParseMode.HTML,
                reply_markup=reply_markup
            )
        
        elif data.startswith("deposit_type_"):
            parts = data.split('_')
            if len(parts) < 4:
                await query.answer("鉂� 袨褕懈斜泻邪 胁 写邪薪薪褘褏 写械锌芯蟹懈褌邪")
                return
                
            term_type = parts[2]
            deposit_type = parts[3]
            
            user_id = context.user_data.get('deposit_user_id')
            amount = context.user_data.get('deposit_amount')
            
            if not user_id or not amount:
                await query.edit_message_text("鉂� 袨褕懈斜泻邪: 写邪薪薪褘械 薪械 薪邪泄写械薪褘. 袧邪褔薪懈褌械 蟹邪薪芯胁芯.")
                return
            
            term_info = DEPOSIT_RATES.get(term_type)
            if not term_info:
                await query.edit_message_text("鉂� 袨褕懈斜泻邪: 薪械胁械褉薪褘泄 褌懈锌 写械锌芯蟹懈褌邪")
                return
            
            user_data = db.get_user(user_id)
            
            if user_data['balance'] < amount:
                await query.edit_message_text("鉂� 袧械写芯褋褌邪褌芯褔薪芯 褋褉械写褋褌胁 薪邪 斜邪谢邪薪褋械")
                return
            
            deposit = {
                'amount': amount,
                'type': 'open' if deposit_type == 'open' else 'closed',
                'term': term_info['term'],
                'interest': term_info['interest'],
                'created_date': datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
                'term_type': term_type
            }
            
            if deposit_type == 'closed':
                end_date = datetime.datetime.now() + datetime.timedelta(days=term_info['term'])
                deposit['end_date'] = end_date.strftime("%Y-%m-%d %H:%M:%S")
            
            if 'deposits' not in user_data:
                user_data['deposits'] = []
            user_data['deposits'].append(deposit)
            user_data['balance'] -= amount
            db.update_user(user_id, user_data)
            
            for key in ['awaiting_deposit_amount', 'deposit_amount', 'deposit_term', 'deposit_user_id']:
                if key in context.user_data:
                    del context.user_data[key]
            
            type_name = "袨褌泻褉褘褌褘泄" if deposit_type == 'open' else "袟邪泻褉褘褌褘泄"
            await query.edit_message_text(
                f"鉁� <b>袛械锌芯蟹懈褌 褍褋锌械褕薪芯 褋芯蟹写邪薪!</b>\n\n"
                f"馃捀 小褍屑屑邪: {format_number(amount)} Vscoin\n"
                f"馃搮 小褉芯泻: {term_info['term']} 写薪械泄\n"
                f"馃搱 袩褉芯褑械薪褌: {term_info['interest']}%\n"
                f"馃攼 孝懈锌: {type_name}\n\n"
                f"馃挵 袙邪褕 斜邪谢邪薪褋: {format_number(user_data['balance'])} Vscoin",
                parse_mode=ParseMode.HTML
            )
        
        elif data == "deposit_withdraw_menu":
            await withdraw_deposit_menu(query)
        
        elif data.startswith("withdraw_deposit_"):
            deposit_index = int(data.split('_')[2])
            user_data = db.get_user(user.id)
            
            if deposit_index >= len(user_data.get('deposits', [])):
                await query.answer("鉂� 袛械锌芯蟹懈褌 薪械 薪邪泄写械薪")
                return
            
            deposit = user_data['deposits'][deposit_index]
            
            if deposit['type'] == 'closed':
                if 'end_date' in deposit:
                    end_date = datetime.datetime.strptime(deposit['end_date'], "%Y-%m-%d %H:%M:%S")
                    if datetime.datetime.now() < end_date:
                        await query.answer("鉂� 协褌芯褌 写械锌芯蟹懈褌 蟹邪泻褉褘褌褘泄. 袛芯卸写懈褌械褋褜 泻芯薪褑邪 褋褉芯泻邪.")
                        return
            
            context.user_data['withdraw_deposit_index'] = deposit_index
            context.user_data['awaiting_withdraw_amount'] = True
            context.user_data['withdraw_user_id'] = user.id
            
            await query.edit_message_text(
                f"馃捀 <b>袧邪锌懈褕懈褌械 褋褍屑屑褍 写谢褟 褋薪褟褌懈褟 褋 写械锌芯蟹懈褌邪</b>\n\n"
                f"袛芯褋褌褍锌薪芯: {format_number(deposit['amount'])} Vscoin\n"
                f"孝懈锌: {'袨褌泻褉褘褌褘泄' if deposit['type'] == 'open' else '袟邪泻褉褘褌褘泄'}",
                parse_mode=ParseMode.HTML
            )
        
        elif data == "bank_back":
            keyboard = [
                [InlineKeyboardButton("馃挸 袛械锌芯蟹懈褌", callback_data="bank_deposit")],
                [InlineKeyboardButton("馃挷 袙蟹褟褌褜 泻褉械写懈褌", callback_data="bank_credit")]
            ]
            reply_markup = InlineKeyboardMarkup(keyboard)
            
            await query.edit_message_text(
                "馃彟 <b>袘邪薪泻芯胁褋泻邪褟 褋懈褋褌械屑邪</b>\n\n"
                "鈩癸笍 袟写械褋褜 胁褘 屑芯卸械褌械 锌芯谢芯卸懈褌褜 写械薪褜谐懈 锌芯写 锌褉芯褑械薪褌 懈谢懈 胁蟹褟褌褜 泻褉械写懈褌 薪邪 薪械泻芯褌芯褉褘泄 褋褉芯泻.",
                parse_mode=ParseMode.HTML,
                reply_markup=reply_markup
            )
        
        else:
            await query.answer("鉂� 袧械懈蟹胁械褋褌薪邪褟 泻芯屑邪薪写邪")
            
    except Exception as e:
        print(f"袨褕懈斜泻邪 胁 deposit_callback: {e}")
        await query.answer("鉂� 袩褉芯懈蟹芯褕谢邪 芯褕懈斜泻邪. 袩芯锌褉芯斜褍泄褌械 褋薪芯胁邪.")
    
    await query.answer()

async def withdraw_deposit_menu(query):
    user = query.from_user
    user_data = db.get_user(user.id)
    
    keyboard = []
    for i, deposit in enumerate(user_data.get('deposits', [])):
        keyboard.append([InlineKeyboardButton(
            f"{format_number(deposit['amount'])} Vscoin - {deposit['term']} 写薪械泄 ({'袨褌泻褉褘褌褘泄' if deposit['type'] == 'open' else '袟邪泻褉褘褌褘泄'})", 
            callback_data=f"withdraw_deposit_{i}"
        )])
    
    keyboard.append([InlineKeyboardButton("鉂� 袨褌屑械薪懈褌褜", callback_data="bank_back")])
    
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    await query.edit_message_text(
        "馃挼 <b>袙褘斜械褉懈褌械 写械锌芯蟹懈褌 写谢褟 褋薪褟褌懈褟 褋褉械写褋褌胁:</b>",
        parse_mode=ParseMode.HTML,
        reply_markup=reply_markup
    )

async def handle_deposit_text(update: Update, context: ContextTypes.DEFAULT_TYPE):
    user = update.effective_user
    text = update.message.text
    
    if context.user_data.get('awaiting_deposit_amount'):
        try:
            amount = parse_bet(text)
            if amount <= 0:
                await update.message.reply_text("鉂� 小褍屑屑邪 写芯谢卸薪邪 斜褘褌褜 锌芯谢芯卸懈褌械谢褜薪芯泄")
                return
            
            user_data = db.get_user(user.id)
            if user_data['balance'] < amount:
                await update.message.reply_text("鉂� 袧械写芯褋褌邪褌芯褔薪芯 褋褉械写褋褌胁")
                return
            
            context.user_data['deposit_amount'] = amount
            context.user_data['deposit_user_id'] = user.id
            context.user_data['awaiting_deposit_amount'] = False
            
            keyboard = [
                [InlineKeyboardButton("3 袛薪褟 (2%)", callback_data="deposit_term_3_days")],
                [InlineKeyboardButton("16 袛薪械泄 (15%)", callback_data="deposit_term_16_days")],
                [InlineKeyboardButton("1 袦械褋褟褑 (25%)", callback_data="deposit_term_30_days")],
                [InlineKeyboardButton("鉂� 袨褌屑械薪懈褌褜", callback_data="bank_back")]
            ]
            reply_markup = InlineKeyboardMarkup(keyboard)
            
            await update.message.reply_text(
                f"馃捀 <b>袙褘斜械褉懈褌械 褋褉芯泻 写械锌芯蟹懈褌邪 写谢褟 褋褍屑屑褘 {format_number(amount)} Vscoin:</b>",
                parse_mode=ParseMode.HTML,
                reply_markup=reply_markup
            )
        except Exception as e:
            print(f"袨褕懈斜泻邪 芯斜褉邪斜芯褌泻懈 褋褍屑屑褘 写械锌芯蟹懈褌邪: {e}")
            await update.message.reply_text("鉂� 袧械胁械褉薪褘泄 褎芯褉屑邪褌 褋褍屑屑褘")
    
    elif context.user_data.get('awaiting_withdraw_amount'):
        try:
            amount = parse_bet(text)
            deposit_index = context.user_data.get('withdraw_deposit_index')
            user_id = context.user_data.get('withdraw_user_id')
            
            if deposit_index is None or user_id != user.id:
                await update.message.reply_text("鉂� 袨褕懈斜泻邪 写邪薪薪褘褏")
                return
            
            user_data = db.get_user(user.id)
            
            if deposit_index >= len(user_data.get('deposits', [])):
                await update.message.reply_text("鉂� 袛械锌芯蟹懈褌 薪械 薪邪泄写械薪")
                return
            
            deposit = user_data['deposits'][deposit_index]
            
            if amount <= 0:
                await update.message.reply_text("鉂� 小褍屑屑邪 写芯谢卸薪邪 斜褘褌褜 锌芯谢芯卸懈褌械谢褜薪芯泄")
                return
            
            if amount > deposit['amount']:
                await update.message.reply_text("鉂� 袧械谢褜蟹褟 褋薪褟褌褜 斜芯谢褜褕械 褔械屑 薪邪 写械锌芯蟹懈褌械")
                return
            
            if deposit['type'] == 'closed':
                if 'end_date' in deposit:
                    end_date = datetime.datetime.strptime(deposit['end_date'], "%Y-%m-%d %H:%M:%S")
                    if datetime.datetime.now() < end_date:
                        await update.message.reply_text("鉂� 协褌芯褌 写械锌芯蟹懈褌 蟹邪泻褉褘褌褘泄. 袛芯卸写懈褌械褋褜 泻芯薪褑邪 褋褉芯泻邪.")
                        return
            
            interest_amount = 0
            if deposit['type'] == 'closed' and 'end_date' in deposit:
                end_date = datetime.datetime.strptime(deposit['end_date'], "%Y-%m-%d %H:%M:%S")
                if datetime.datetime.now() >= end_date:
                    interest_amount = int(deposit['amount'] * (deposit['interest'] / 100))
            
            total_amount = amount + interest_amount
            
            deposit['amount'] -= amount
            user_data['balance'] += total_amount
            
            if deposit['amount'] <= 0:
                user_data['deposits'].pop(deposit_index)
            
            db.update_user(user.id, user_data)
            
            for key in ['awaiting_withdraw_amount', 'withdraw_deposit_index', 'withdraw_user_id']:
                if key in context.user_data:
                    del context.user_data[key]
            
            await update.message.reply_text(
                f"鉁� <b>小褉械写褋褌胁邪 褍褋锌械褕薪芯 褋薪褟褌褘!</b>\n\n"
                f"馃捀 小薪褟褌芯: {format_number(amount)} Vscoin\n"
                f"馃搱 袩褉芯褑械薪褌褘: {format_number(interest_amount)} Vscoin\n"
                f"馃挵 袠褌芯谐芯 锌芯谢褍褔械薪芯: {format_number(total_amount)} Vscoin\n"
                f"馃挸 袨褋褌邪褌芯泻 薪邪 写械锌芯蟹懈褌械: {format_number(deposit['amount'])} Vscoin\n"
                f"馃彟 袙邪褕 斜邪谢邪薪褋: {format_number(user_data['balance'])} Vscoin",
                parse_mode=ParseMode.HTML
            )
        except Exception as e:
            print(f"袨褕懈斜泻邪 芯斜褉邪斜芯褌泻懈 褋薪褟褌懈褟 写械锌芯蟹懈褌邪: {e}")
            await update.message.reply_text("鉂� 袧械胁械褉薪褘泄 褎芯褉屑邪褌 褋褍屑屑褘")

async def credit_menu(query):
    user = query.from_user
    user_data = db.get_user(user.id)
    
    active_credit = None
    for credit in user_data.get('credits', []):
        if credit.get('status') == 'approved':
            active_credit = credit
            break
    
    if active_credit:
        amount_to_return = int(active_credit['amount'] * (1 + CREDIT_INTEREST/100))
        
        await query.edit_message_text(
            f"馃挷 <b>校 胁邪褋 械褋褌褜 邪泻褌懈胁薪褘泄 泻褉械写懈褌</b>\n\n"
            f"馃捀 小褍屑屑邪: {format_number(active_credit['amount'])} Vscoin\n"
            f"馃搮 小褉芯泻: {active_credit['term']} 写薪械泄\n"
            f"馃搱 袩褉芯褑械薪褌: {CREDIT_INTEREST}%\n"
            f"馃挵 袣 胁芯蟹胁褉邪褌褍: {format_number(amount_to_return)} Vscoin\n\n"
            f"袛谢褟 锌芯谐邪褕械薪懈褟 懈褋锌芯谢褜蟹褍泄褌械 泻芯屑邪薪写褍 /credit",
            parse_mode=ParseMode.HTML
        )
        return
    
    keyboard = [
        [InlineKeyboardButton("馃捀 袩芯写邪褌褜 蟹邪褟胁泻褍", callback_data="credit_apply")],
        [InlineKeyboardButton("鉂� 袨褌屑械薪懈褌褜", callback_data="bank_back")]
    ]
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    await query.edit_message_text(
        "馃挷 <b>袦械薪褞 泻褉械写懈褌芯胁</b>\n\n"
        "鈩癸笍 袟写械褋褜 胁褘 屑芯卸械褌械 胁蟹褟褌褜 褋褍屑屑褍 写械薪械谐 薪邪 泻邪泻芯泄-谢懈斜芯 褋褉芯泻 褋 锌褉芯褑械薪褌芯屑\n\n"
        f"馃搱 袩褉芯褑械薪褌薪邪褟 褋褌邪胁泻邪: {CREDIT_INTEREST}%\n"
        "鈴� 小褉芯泻: 芯褌 1 写芯 60 写薪械泄\n\n"
        "袛谢褟 锌芯写邪褔懈 蟹邪褟胁泻懈 薪邪卸屑懈褌械 泻薪芯锌泻褍 薪懈卸械:",
        parse_mode=ParseMode.HTML,
        reply_markup=reply_markup
    )

async def credit_callback(update: Update, context: ContextTypes.DEFAULT_TYPE):
    query = update.callback_query
    data = query.data
    
    if data == "credit_apply":
        context.user_data['awaiting_credit_amount'] = True
        await query.edit_message_text(
            "馃挷 <b>袧邪锌懈褕懈褌械 褋褍屑屑褍 泻芯褌芯褉褍褞 褏芯褌懈褌械 胁蟹褟褌褜 胁 泻褉械写懈褌</b>",
            parse_mode=ParseMode.HTML
        )
    elif data.startswith("credit_approve_"):
        parts = data.split('_')
        user_id = int(parts[2])
        amount = int(parts[3])
        term = int(parts[4])
        
        user_data = db.get_user(user_id)
        user_data['balance'] += amount
        
        for credit in user_data['credits']:
            if (credit['amount'] == amount and 
                credit['term'] == term and 
                credit['status'] == 'pending'):
                credit['status'] = 'approved'
                credit['approval_date'] = datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")
                break
        
        db.update_user(user_id, user_data)
        
        await query.edit_message_text(
            f"鉁� 袣褉械写懈褌 芯写芯斜褉械薪!\n"
            f"袩芯谢褜蟹芯胁邪褌械谢褜: {user_data['username']}\n"
            f"小褍屑屑邪: {format_number(amount)} Vscoin\n"
            f"小褉芯泻: {term} 写薪械泄"
        )
        
        try:
            await context.bot.send_message(
                chat_id=user_id,
                text=f"鉁� <b>袙邪屑 芯写芯斜褉懈谢懈 泻褉械写懈褌!</b>\n\n"
                     f"馃捀 小褍屑屑邪: {format_number(amount)} Vscoin\n"
                     f"馃搮 小褉芯泻: {term} 写薪械泄\n"
                     f"馃搱 袩褉芯褑械薪褌: {CREDIT_INTEREST}%\n\n"
                     f"馃挵 袙邪褕 斜邪谢邪薪褋: {format_number(user_data['balance'])} Vscoin\n\n"
                     f"鈩癸笍 <b>袛谢褟 锌芯谐邪褕械薪懈褟 泻褉械写懈褌邪 懈褋锌芯谢褜蟹褍泄褌械 泻芯屑邪薪写褍 /credit</b>\n"
                     f"鈿狅笍 袩褉懈 薪械胁褘锌谢邪褌械 写械薪械谐 邪泻泻邪褍薪褌 斜褍写械褌 蟹邪斜邪薪械薪 薪邪 褋褉芯泻 1 屑械褋褟褑",
                parse_mode=ParseMode.HTML
            )
        except:
            pass
        
    elif data.startswith("credit_reject_"):
        parts = data.split('_')
        user_id = int(parts[2])
        
        user_data = db.get_user(user_id)
        
        user_data['credits'] = [credit for credit in user_data['credits'] 
                               if not (credit['status'] == 'pending')]
        
        db.update_user(user_id, user_data)
        
        await query.edit_message_text(
            f"鉂� 袣褉械写懈褌 芯褌泻谢芯薪械薪!\n"
            f"袩芯谢褜蟹芯胁邪褌械谢褜: {user_data['username']}"
        )
        
        try:
            await context.bot.send_message(
                chat_id=user_id,
                text="鉂� <b>袙邪屑 芯褌泻邪蟹邪谢懈 胁 泻褉械写懈褌械</b>\n\n"
                     "袩芯写邪泄褌械 蟹邪褟胁泻褍 锌芯蟹卸械",
                parse_mode=ParseMode.HTML
            )
        except:
            pass
    
    await query.answer()

async def handle_bank_text(update: Update, context: ContextTypes.DEFAULT_TYPE):
    user = update.effective_user
    text = update.message.text
    
    if context.user_data.get('awaiting_deposit_amount'):
        try:
            amount = parse_bet(text)
            if amount <= 0:
                await update.message.reply_text("鉂� 小褍屑屑邪 写芯谢卸薪邪 斜褘褌褜 锌芯谢芯卸懈褌械谢褜薪芯泄")
                return
            
            user_data = db.get_user(user.id)
            if user_data['balance'] < amount:
                await update.message.reply_text("鉂� 袧械写芯褋褌邪褌芯褔薪芯 褋褉械写褋褌胁")
                return
            
            context.user_data['deposit_amount'] = amount
            context.user_data['deposit_user_id'] = user.id
            context.user_data['awaiting_deposit_amount'] = False
            
            keyboard = [
                [InlineKeyboardButton("3 袛薪褟 (2%)", callback_data="deposit_term_3_days")],
                [InlineKeyboardButton("16 袛薪械泄 (15%)", callback_data="deposit_term_16_days")],
                [InlineKeyboardButton("1 袦械褋褟褑 (25%)", callback_data="deposit_term_30_days")],
                [InlineKeyboardButton("鉂� 袨褌屑械薪懈褌褜", callback_data="bank_back")]
            ]
            reply_markup = InlineKeyboardMarkup(keyboard)
            
            await update.message.reply_text(
                "馃捀 <b>袙褘斜械褉懈褌械 褋褉芯泻 写械锌芯蟹懈褌邪:</b>",
                parse_mode=ParseMode.HTML,
                reply_markup=reply_markup
            )
        except:
            await update.message.reply_text("鉂� 袧械胁械褉薪褘泄 褎芯褉屑邪褌 褋褍屑屑褘")
    
    elif context.user_data.get('awaiting_withdraw_amount'):
        try:
            amount = parse_bet(text)
            deposit_index = context.user_data['withdraw_deposit_index']
            
            user_data = db.get_user(user.id)
            deposit = user_data['deposits'][deposit_index]
            
            if amount <= 0:
                await update.message.reply_text("鉂� 小褍屑屑邪 写芯谢卸薪邪 斜褘褌褜 锌芯谢芯卸懈褌械谢褜薪芯泄")
                return
            
            if amount > deposit['amount']:
                await update.message.reply_text("鉂� 袧械谢褜蟹褟 褋薪褟褌褜 斜芯谢褜褕械 褔械屑 薪邪 写械锌芯蟹懈褌械")
                return
            
            created_date = datetime.datetime.strptime(deposit['created_date'], "%Y-%m-%d %H:%M:%S")
            days_passed = (datetime.datetime.now() - created_date).days
            
            interest_amount = 0
            if days_passed >= deposit['term']:
                interest_amount = int(deposit['amount'] * (deposit['interest'] / 100))
            
            total_amount = amount + interest_amount
            
            deposit['amount'] -= amount
            user_data['balance'] += total_amount
            
            if deposit['amount'] <= 0:
                user_data['deposits'].pop(deposit_index)
            
            db.update_user(user.id, user_data)
            
            for key in ['awaiting_withdraw_amount', 'withdraw_deposit_index']:
                if key in context.user_data:
                    del context.user_data[key]
            
            await update.message.reply_text(
                f"鉁� <b>小褉械写褋褌胁邪 褍褋锌械褕薪芯 褋薪褟褌褘!</b>\n\n"
                f"馃捀 小薪褟褌芯: {format_number(amount)} Vscoin\n"
                f"馃搱 袩褉芯褑械薪褌褘: {format_number(interest_amount)} Vscoin\n"
                f"馃挵 袠褌芯谐芯 锌芯谢褍褔械薪芯: {format_number(total_amount)} Vscoin\n"
                f"馃挸 袨褋褌邪褌芯泻 薪邪 写械锌芯蟹懈褌械: {format_number(deposit['amount'])} Vscoin\n"
                f"馃彟 袙邪褕 斜邪谢邪薪褋: {format_number(user_data['balance'])} Vscoin",
                parse_mode=ParseMode.HTML
            )
        except:
            await update.message.reply_text("鉂� 袧械胁械褉薪褘泄 褎芯褉屑邪褌 褋褍屑屑褘")
    
    elif context.user_data.get('awaiting_credit_amount'):
        try:
            amount = parse_bet(text)
            if amount <= 0:
                await update.message.reply_text("鉂� 小褍屑屑邪 写芯谢卸薪邪 斜褘褌褜 锌芯谢芯卸懈褌械谢褜薪芯泄")
                return
            
            context.user_data['credit_amount'] = amount
            context.user_data['awaiting_credit_amount'] = False
            context.user_data['awaiting_credit_term'] = True
            
            await update.message.reply_text(
                "馃搮 <b>袧邪锌懈褕懈褌械 泻芯谢懈褔械褋褌胁芯 写薪械泄 薪邪 褋泻芯谢褜泻芯 褏芯褌懈褌械 胁蟹褟褌褜 泻褉械写懈褌 (芯褌 1 写芯 60)</b>",
                parse_mode=ParseMode.HTML
            )
        except:
            await update.message.reply_text("鉂� 袧械胁械褉薪褘泄 褎芯褉屑邪褌 褋褍屑屑褘")
    
    elif context.user_data.get('awaiting_credit_term'):
        try:
            term = int(text)
            if term < 1 or term > 60:
                await update.message.reply_text("鉂� 小褉芯泻 写芯谢卸械薪 斜褘褌褜 芯褌 1 写芯 60 写薪械泄")
                return
            
            amount = context.user_data['credit_amount']
            user_data = db.get_user(user.id)
            
            credit = {
                'amount': amount,
                'term': term,
                'interest': CREDIT_INTEREST,
                'status': 'pending',
                'application_date': datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")
            }
            
            if 'credits' not in user_data:
                user_data['credits'] = []
            user_data['credits'].append(credit)
            db.update_user(user.id, user_data)
            
            for key in ['credit_amount', 'awaiting_credit_term']:
                if key in context.user_data:
                    del context.user_data[key]
            
            for admin_id in ADMIN_IDS:
                try:
                    keyboard = [
                        [InlineKeyboardButton("鉁� 袨写芯斜褉懈褌褜", callback_data=f"credit_approve_{user.id}_{amount}_{term}"),
                         InlineKeyboardButton("鉂� 袨褌泻谢芯薪懈褌褜", callback_data=f"credit_reject_{user.id}")]
                    ]
                    reply_markup = InlineKeyboardMarkup(keyboard)
                    
                    await context.bot.send_message(
                        chat_id=admin_id,
                        text=f"馃搵 <b>袧芯胁邪褟 蟹邪褟胁泻邪 薪邪 泻褉械写懈褌</b>\n\n"
                             f"馃懁 袩芯谢褜蟹芯胁邪褌械谢褜: {user.full_name} (@{user.username})\n"
                             f"馃啍 ID: {user.id}\n"
                             f"馃捀 小褍屑屑邪: {format_number(amount)} Vscoin\n"
                             f"馃搮 小褉芯泻: {term} 写薪械泄\n"
                             f"馃搱 袩褉芯褑械薪褌: {CREDIT_INTEREST}%",
                        parse_mode=ParseMode.HTML,
                        reply_markup=reply_markup
                    )
                except:
                    continue
            
            await update.message.reply_text(
                "鉁� <b>袙邪褕邪 蟹邪褟胁泻邪 薪邪 泻褉械写懈褌 芯褌锌褉邪胁谢械薪邪!</b>\n\n"
                "袨卸懈写邪泄褌械 褉械褕械薪懈褟 邪写屑懈薪懈褋褌褉邪褌芯褉邪.",
                parse_mode=ParseMode.HTML
            )
        except ValueError:
            await update.message.reply_text("鉂� 袧械胁械褉薪褘泄 褎芯褉屑邪褌 褋褉芯泻邪")

# 袠袚袪蝎
def calculate_score(cards):
    score = 0
    aces = 0
    
    for card in cards:
        rank = card[:-2]
        if rank in ['J', 'Q', 'K']:
            score += 10
        elif rank == 'A':
            aces += 1
            score += 11
        else:
            score += int(rank)
    
    while score > 21 and aces > 0:
        score -= 10
        aces -= 1
    
    return score

async def game_command(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """袣芯屑邪薪写邪 /game - 锌芯泻邪蟹褘胁邪械褌 袙小袝 懈谐褉褘 泻芯褌芯褉褘械 械褋褌褜 胁 斜芯褌械"""
    
    game_text = """馃幃 <b>袛袨小孝校袩袧蝎袝 袠袚袪蝎</b>

馃挘 <code>/mines [褋褌邪胁泻邪] [1-6]</code>
馃洉 <code>/tower [褋褌邪胁泻邪] [1-4]</code>
馃挵 <code>/gold [褋褌邪胁泻邪]</code>
馃幈 <code>/roulette [褋褌邪胁泻邪] [0-36/泻/褔]</code>
鈾ｏ笍 <code>/21 [褋褌邪胁泻邪]</code>
馃幉 <code>/cubes [褋褌邪胁泻邪] [1-6]</code>
鈫曪笍 <code>/hilo [褋褌邪胁泻邪]</code>
鈿斤笍 <code>/football [褋褌邪胁泻邪]</code>
馃弨 <code>/basketball [褋褌邪胁泻邪]</code>
馃徍 <code>/pyramid [褋褌邪胁泻邪] [1-2]</code>
馃棟锔� <code>/chest [褋褌邪胁泻邪]</code>
鈿旓笍 <code>/duel [褋褌邪胁泻邪] [1-5]</code>
鉁傦笍 <code>/rps [褋褌邪胁泻邪]</code>
馃挵 <code>/allin</code>

路路路路路路路路路路路路路路路路路路路路路
鈫楋笍 小褌褉邪薪懈褑邪 1/1"""
    
    # 袣薪芯锌泻邪 褋 锌褉邪胁懈谢邪屑懈 (褋褋褘谢泻邪)
    keyboard = [
        [InlineKeyboardButton("馃摉 袩袪袗袙袠袥袗 袠袚袪", url="https://telegra.ph/Pravila-Vmines-Bot-12-23")]  # 孝袙袨携 小小蝎袥袣袗
    ]
    
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    await update.message.reply_text(
        game_text, 
        parse_mode=ParseMode.HTML,
        reply_markup=reply_markup
    )
# 袠谢懈 械褋谢懈 泻薪芯锌泻邪 写芯谢卸薪邪 斜褘褌褜 callback, 薪芯 薪械 写械谢邪褌褜 薪懈褔械谐芯:
async def game_callback(update: Update, context: ContextTypes.DEFAULT_TYPE):
    query = update.callback_query
    data = query.data
    
    if data == "game_rules":
        # 袩褉芯褋褌芯 芯褌胁械褔邪械屑 褔褌芯 泻薪芯锌泻邪 薪邪卸邪褌邪
        await query.answer("袨褌泻褉褘胁邪褞 锌褉邪胁懈谢邪...")
        # 袦芯卸薪芯 薪懈褔械谐芯 薪械 写械谢邪褌褜 懈谢懈 芯褌泻褉褘褌褜 褋褋褘谢泻褍
        # await context.bot.openWebApp() 械褋谢懈 薪褍卸薪芯
    
    await query.answer()
    
   # ============ 袣袨袧小孝袗袧孝蝎 小袠小孝袝袦蝎 效袝袣袨袙 ============
CHECKBOOK_PRICE = 100000  # 100,000 VsCoin 蟹邪 褔械泻芯胁褍褞 泻薪懈卸泻褍
MIN_CHECK_AMOUNT = 100  # 袦懈薪懈屑褍屑 100 VsCoin
MAX_CHECK_AMOUNT = 1000000  # 袦邪泻褋懈屑褍屑 1,000,000 VsCoin
MAX_CHECK_ACTIVATIONS = 1000000  # 袨谐褉邪薪懈褔械薪懈械 锌芯 褋褍屑屑邪褉薪芯泄 褋褍屑屑械
CHECK_EXPIRY_DAYS = 30  # 效械泻懈 写械泄褋褌胁懈褌械谢褜薪褘 30 写薪械泄

# ============ 肖校袧袣笑袠袠 小袠小孝袝袦蝎 效袝袣袨袙 ============

async def check_command(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """袣芯屑邪薪写邪 /check - 褋懈褋褌械屑邪 褔械泻芯胁"""
    user = update.effective_user
    user_data = db.get_user(user.id)
    
    # 袩褉芯胁械褉褟械屑, 械褋褌褜 谢懈 褔械泻芯胁邪褟 泻薪懈卸泻邪
    if not db.has_checkbook(user.id):
        # 袩褉械写谢邪谐邪械屑 泻褍锌懈褌褜 褔械泻芯胁褍褞 泻薪懈卸泻褍
        user_link = f'<a href="tg://user?id={user.id}">{user.full_name}</a>'
        
        keyboard = [
            [InlineKeyboardButton("鉁� 袛邪", callback_data="check_buy_confirm"),
             InlineKeyboardButton("鉂� 袧械褌", callback_data="check_cancel")]
        ]
        reply_markup = InlineKeyboardMarkup(keyboard)
        
        await update.message.reply_text(
            f"{user_link}, 袙褘 褏芯褌懈褌械 锌褉懈芯斜褉械褋褌懈 褔械泻芯胁褍褞 泻薪懈卸泻褍\n"
            f"蟹邪 {format_number(CHECKBOOK_PRICE)} VsCoin?",
            parse_mode=ParseMode.HTML,
            reply_markup=reply_markup
        )
        return
    
    # 袝褋谢懈 褔械泻芯胁邪褟 泻薪懈卸泻邪 械褋褌褜, 锌芯泻邪蟹褘胁邪械屑 屑械薪褞
    await show_check_menu(update.message, user, user_data)

async def show_check_menu(message, user, user_data=None):
    """袩芯泻邪蟹邪褌褜 屑械薪褞 褔械泻芯胁芯泄 泻薪懈卸泻懈"""
    if user_data is None:
        user_data = db.get_user(user.id)
    
    user_link = f'<a href="tg://user?id={user.id}">{user.full_name}</a>'
    
    keyboard = [
        [InlineKeyboardButton("馃Ь 小芯蟹写邪褌褜 效械泻", callback_data="check_create")],
        [InlineKeyboardButton("馃搵 袦芯懈 效械泻懈", callback_data="check_my")],
        [InlineKeyboardButton("鉂� 袟邪泻褉褘褌褜", callback_data="check_close")]
    ]
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    text = (
        f"馃Ь <b>效袝袣袨袙袗携 袣袧袠袞袣袗</b>\n"
        f"路路路路路路路路路路路路路路路路路路路路路\n"
        f"鈿★笍 {user_link}, 蟹写械褋褜 褌褘 屑芯卸械褕褜 褋芯蟹写邪褌褜 褔械泻 懈 芯褌锌褉邪胁懈褌褜 VsCoin 谢褞斜芯屑褍 锌芯谢褜蟹芯胁邪褌械谢褞 斜械蟹 泻芯屑懈褋褋懈懈.\n\n"
        f"馃挵 <b>袘邪谢邪薪褋:</b> {format_number(user_data['balance'])} Vscoin\n"
        f"鈩癸笍 <i>小褍屑屑邪 褔械泻邪: 芯褌 {MIN_CHECK_AMOUNT} 写芯 {format_number(MAX_CHECK_AMOUNT)} VsCoin</i>"
    )
    
    if isinstance(message, Update):
        await message.message.reply_text(text, parse_mode=ParseMode.HTML, reply_markup=reply_markup)
    else:
        await message.reply_text(text, parse_mode=ParseMode.HTML, reply_markup=reply_markup)

async def check_callback(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """袨斜褉邪斜芯褌褔懈泻 callback 褔械泻芯胁"""
    query = update.callback_query
    user = query.from_user
    data = query.data
    
    await query.answer()
    
    if data == "check_close" or data == "check_cancel":
        await query.message.delete()
        return
    
    elif data == "check_buy_confirm":
        success, message = db.buy_checkbook(user.id)
        
        if success:
            user_data = db.get_user(user.id)
            await query.edit_message_text(
                f"鉁� <b>袙褘 褍褋锌械褕薪芯 泻褍锌懈谢懈 褔械泻芯胁褍褞 泻薪懈卸泻褍!</b>\n"
                f"路路路路路路路路路路路路路路路路路路路路路\n"
                f"馃挵 <b>袘邪谢邪薪褋:</b> {format_number(user_data['balance'])} Vscoin\n\n"
                f"孝械锌械褉褜 胁褘 屑芯卸械褌械 褋芯蟹写邪胁邪褌褜 褔械泻懈 褔械褉械蟹 屑械薪褞.",
                parse_mode=ParseMode.HTML
            )
        else:
            await query.edit_message_text(f"鉂� {message}")
        
        return
    
    elif data == "check_create":
        user_data = db.get_user(user.id)
        
        # 袨褔懈褖邪械屑 锌褉械写褘写褍褖懈械 写邪薪薪褘械
        context.user_data[f'check_create_{user.id}'] = {
            'step': 'amount',
            'amount': None,
            'activations': None,
            'password': None,
            'description': None
        }
        
        max_amount = min(MAX_CHECK_AMOUNT, user_data['balance'])
        
        # 小芯蟹写邪械屑 泻薪芯锌泻懈 褋 褋褍屑屑邪屑懈
        amounts = []
        
        # 袛芯斜邪胁谢褟械屑 褋褌邪薪写邪褉褌薪褘械 褋褍屑屑褘
        if max_amount >= 100:
            amounts.append(100)
        if max_amount >= 500:
            amounts.append(500)
        if max_amount >= 1000:
            amounts.append(1000)
        if max_amount >= 5000:
            amounts.append(5000)
        if max_amount >= 10000:
            amounts.append(10000)
        if max_amount >= 50000:
            amounts.append(50000)
        
        # 袛芯斜邪胁谢褟械屑 屑邪泻褋懈屑邪谢褜薪褍褞 褋褍屑屑褍, 械褋谢懈 芯薪邪 斜芯谢褜褕械 0
        if max_amount > 0:
            amounts.append(max_amount)
        
        keyboard_rows = []
        
        # 袚褉褍锌锌懈褉褍械屑 泻薪芯锌泻懈 锌芯 2 胁 褉褟写
        for i in range(0, len(amounts), 2):
            row = []
            if i < len(amounts):
                amount1 = amounts[i]
                row.append(InlineKeyboardButton(
                    f"{format_number(amount1)}", 
                    callback_data=f"check_amount_{amount1}"
                ))
            if i + 1 < len(amounts):
                amount2 = amounts[i + 1]
                row.append(InlineKeyboardButton(
                    f"{format_number(amount2)}", 
                    callback_data=f"check_amount_{amount2}"
                ))
            if row:
                keyboard_rows.append(row)
        
        keyboard_rows.append([InlineKeyboardButton("馃摑 袙胁械褋褌懈 褋胁芯褞 褋褍屑屑褍", callback_data="check_custom_amount")])
        keyboard_rows.append([InlineKeyboardButton("馃敊 袧邪蟹邪写", callback_data="check_back")])
        
        reply_markup = InlineKeyboardMarkup(keyboard_rows)
        
        await query.edit_message_text(
            f"馃捀 <b>袙蝎袘袝袪袠 小校袦袦校 效袝袣袗</b>\n"
            f"路路路路路路路路路路路路路路路路路路路路路\n"
            f"馃挵 <b>袘邪谢邪薪褋:</b> {format_number(user_data['balance'])} Vscoin\n"
            f"馃搳 <b>袦邪泻褋懈屑褍屑:</b> {format_number(max_amount)} Vscoin\n\n"
            f"鈩癸笍 袙褘斜械褉懈褌械 褋褍屑屑褍 懈蟹 锌褉械写谢芯卸械薪薪褘褏 懈谢懈 胁胁械写懈褌械 褋胁芯褞.\n"
            f"<code>袩褉懈屑械褉: 5000 懈谢懈 5泻 懈谢懈 5.5泻</code>",
            parse_mode=ParseMode.HTML,
            reply_markup=reply_markup
        )
        return
    
    elif data == "check_custom_amount":
        # 校褋褌邪薪邪胁谢懈胁邪械屑 褎谢邪谐 写谢褟 胁胁芯写邪 褌械泻褋褌邪
        context.user_data[f'check_input_{user.id}'] = 'amount'
        
        await query.edit_message_text(
            f"馃捀 <b>袙袙袝袛袠孝袝 小校袦袦校 效袝袣袗</b>\n"
            f"路路路路路路路路路路路路路路路路路路路路路\n"
            f"馃挵 <b>袘邪谢邪薪褋:</b> {format_number(db.get_user(user.id)['balance'])} Vscoin\n\n"
            f"鈩癸笍 袙胁械写懈褌械 褋褍屑屑褍 芯褌 {MIN_CHECK_AMOUNT} 写芯 {format_number(MAX_CHECK_AMOUNT)} VsCoin\n\n"
            f"<b>袩褉懈屑械褉褘:</b>\n"
            f"<code>5000</code> - 5,000 Vscoin\n"
            f"<code>10泻</code> - 10,000 Vscoin\n"
            f"<code>1.5泻</code> - 1,500 Vscoin\n"
            f"<code>100000</code> - 100,000 Vscoin\n\n"
            f"鉂� <b>袨褌屑械薪邪:</b> /cancel",
            parse_mode=ParseMode.HTML
        )
        return
    
    elif data.startswith("check_amount_"):
        try:
            amount_str = data.replace("check_amount_", "")
            amount = int(amount_str)
            await process_check_amount(query, context, user, amount)
        except ValueError:
            await query.answer("鉂� 袨褕懈斜泻邪: 薪械胁械褉薪褘泄 褎芯褉屑邪褌 褋褍屑屑褘")
        return
    
    elif data == "check_act_min":
        user_id = user.id
        if f'check_create_{user_id}' in context.user_data:
            amount = context.user_data[f'check_create_{user_id}']['amount']
            activations = 1
            await create_check_final(query, context, user, amount, activations)
        return
    
    elif data == "check_act_max":
        user_id = user.id
        if f'check_create_{user_id}' in context.user_data:
            amount = context.user_data[f'check_create_{user_id}']['amount']
            user_data = db.get_user(user.id)
            # 袦邪泻褋懈屑褍屑 邪泻褌懈胁邪褑懈泄 锌芯 锌褉邪胁懈谢褍: 1,000,000 / amount (芯泻褉褍谐谢褟械屑 胁薪懈蟹)
            max_activations_by_limit = 1000000 // amount
            # 袦邪泻褋懈屑褍屑 锌芯 斜邪谢邪薪褋褍
            max_activations_by_balance = user_data['balance'] // amount
            # 袘械褉械屑 屑懈薪懈屑邪谢褜薪芯械 懈蟹 写胁褍褏
            activations = min(max_activations_by_limit, max_activations_by_balance)
            if activations < 1:
                await query.answer("鉂� 袧械写芯褋褌邪褌芯褔薪芯 褋褉械写褋褌胁 写谢褟 褋芯蟹写邪薪懈褟 褔械泻邪")
                return
            await create_check_final(query, context, user, amount, activations)
        return
    
    elif data == "check_my":
        await show_user_checks_menu(query, user)
        return
    
    elif data == "check_back":
        user_data = db.get_user(user.id)
        await show_check_menu(query.message, user, user_data)
        return
    
    elif data.startswith("check_copy_"):
        check_id = data.replace("check_copy_", "")
        check_data = db.get_check(check_id)
        if check_data:
            # 肖芯褉屑懈褉褍械屑 褋褋褘谢泻褍 薪邪 褔械泻 褋 锌褉邪胁懈谢褜薪褘屑 懈屑械薪械屑 斜芯褌邪
            check_link = f"https://t.me/vsmines_bot?start=check_{check_data['id']}"
            short_id = check_data['id'][:8]  # 袩芯泻邪蟹褘胁邪械屑 锌械褉胁褘械 8 褋懈屑胁芯谢芯胁
            
            copy_text = (
                f"馃搵 <b>小褋褘谢泻邪 薪邪 褔械泻 #{short_id} 褋泻芯锌懈褉芯胁邪薪邪!</b>\n\n"
                f"馃敆 小褋褘谢泻邪:\n"
                f"<code>{check_link}</code>\n\n"
                f"馃搸 袧邪卸屑懈褌械 懈 褍写械褉卸懈胁邪泄褌械 褋褋褘谢泻褍, 褔褌芯斜褘 褋泻芯锌懈褉芯胁邪褌褜\n"
                f"馃摛 袩芯写械谢懈褌械褋褜 褝褌芯泄 褋褋褘谢泻芯泄 褋 写褉褍蟹褜褟屑懈"
            )
            await query.edit_message_text(
                copy_text,
                parse_mode=ParseMode.HTML
            )
        else:
            await query.answer("鉂� 效械泻 薪械 薪邪泄写械薪")
        return
    
    elif data.startswith("check_manage_"):
        check_id = data.replace("check_manage_", "")
        await show_check_manage_menu(query, user, check_id)
        return
    
    elif data.startswith("check_setpass_"):
        check_id = data.replace("check_setpass_", "")
        context.user_data[f'check_setpass_{user.id}'] = check_id
        context.user_data[f'check_input_{user.id}'] = 'password'
        
        await query.edit_message_text(
            "馃攼 <b>校小孝袗袧袨袙袠孝鞋 袩袗袪袨袥鞋 袛袥携 效袝袣袗</b>\n"
            "路路路路路路路路路路路路路路路路路路路路路\n\n"
            "袙胁械写懈褌械 锌邪褉芯谢褜 写谢褟 褔械泻邪:\n"
            "鈩癸笍 袩邪褉芯谢褜 写芯谢卸械薪 褋芯写械褉卸邪褌褜 芯褌 4 写芯 20 褋懈屑胁芯谢芯胁\n"
            "鉂� 袛谢褟 褍写邪谢械薪懈褟 锌邪褉芯谢褟 胁胁械写懈褌械 '0'\n\n"
            "鉂� <b>袨褌屑械薪邪:</b> /cancel",
            parse_mode=ParseMode.HTML
        )
        return
    
    elif data.startswith("check_setdesc_"):
        check_id = data.replace("check_setdesc_", "")
        context.user_data[f'check_setdesc_{user.id}'] = check_id
        context.user_data[f'check_input_{user.id}'] = 'description'
        
        await query.edit_message_text(
            "馃摑 <b>袛袨袘袗袙袠孝鞋/袠袟袦袝袧袠孝鞋 袨袩袠小袗袧袠袝 效袝袣袗</b>\n"
            "路路路路路路路路路路路路路路路路路路路路路\n\n"
            "袙胁械写懈褌械 芯锌懈褋邪薪懈械 写谢褟 褔械泻邪:\n"
            "鈩癸笍 袨锌懈褋邪薪懈械 屑芯卸械褌 褋芯写械褉卸邪褌褜 写芯 100 褋懈屑胁芯谢芯胁\n"
            "鉂� 袛谢褟 褍写邪谢械薪懈褟 芯锌懈褋邪薪懈褟 胁胁械写懈褌械 '0'\n\n"
            "鉂� <b>袨褌屑械薪邪:</b> /cancel",
            parse_mode=ParseMode.HTML
        )
        return
    
    elif data.startswith("check_delete_"):
        check_id = data.replace("check_delete_", "")
        check_data = db.get_check(check_id)
        
        if check_data:
            # 袩褉芯胁械褉褟械屑, 褔褌芯 锌芯谢褜蟹芯胁邪褌械谢褜 褟胁谢褟械褌褋褟 褋芯蟹写邪褌械谢械屑 褔械泻邪
            if check_data['creator_id'] != user.id:
                await query.answer("鉂� 袙褘 薪械 褟胁谢褟械褌械褋褜 褋芯蟹写邪褌械谢械屑 褝褌芯谐芯 褔械泻邪")
                return
            
            keyboard = [
                [InlineKeyboardButton("鉁� 袛邪, 褍写邪谢懈褌褜", callback_data=f"check_delete_confirm_{check_id}")],
                [InlineKeyboardButton("鉂� 袧械褌, 芯褌屑械薪邪", callback_data=f"check_manage_{check_id}")]
            ]
            reply_markup = InlineKeyboardMarkup(keyboard)
            
            remaining_activations = check_data['total_activations'] - check_data['used_activations']
            refund_amount = remaining_activations * check_data['amount']
            
            short_id = check_data['id'][:8]
            
            await query.edit_message_text(
                f"馃棏 <b>校袛袗袥袠孝鞋 效袝袣 #{short_id}</b>\n"
                f"路路路路路路路路路路路路路路路路路路路路路\n"
                f"馃挵 小褍屑屑邪 蟹邪 邪泻褌懈胁邪褑懈褞: {format_number(check_data['amount'])} Vscoin\n"
                f"馃敇 袗泻褌懈胁邪褑懈泄: {check_data['used_activations']}/{check_data['total_activations']}\n"
                f"馃捀 袣 胁芯蟹胁褉邪褌褍: {format_number(refund_amount)} Vscoin\n\n"
                f"鈿狅笍 <b>袙褘 褍胁械褉械薪褘, 褔褌芯 褏芯褌懈褌械 褍写邪谢懈褌褜 褝褌芯褌 褔械泻?</b>\n"
                f"鈩癸笍 袧械懈褋锌芯谢褜蟹芯胁邪薪薪褘械 褋褉械写褋褌胁邪 斜褍写褍褌 胁芯蟹胁褉邪褖械薪褘 薪邪 胁邪褕 斜邪谢邪薪褋.",
                parse_mode=ParseMode.HTML,
                reply_markup=reply_markup
            )
        return
    
    elif data.startswith("check_delete_confirm_"):
        check_id = data.replace("check_delete_confirm_", "")
        success, message = db.delete_check(check_id, user.id)
        
        if success:
            await query.edit_message_text(f"鉁� {message}")
        else:
            await query.edit_message_text(f"鉂� {message}")
        return

async def process_check_amount(query, context, user, amount):
    """袨斜褉邪斜芯褌泻邪 胁褘斜褉邪薪薪芯泄 褋褍屑屑褘 褔械泻邪"""
    user_data = db.get_user(user.id)
    
    # 袩褉芯胁械褉褟械屑 褋褍屑屑褍
    if amount < MIN_CHECK_AMOUNT:
        await query.answer(f"鉂� 袦懈薪懈屑邪谢褜薪邪褟 褋褍屑屑邪: {MIN_CHECK_AMOUNT} Vscoin")
        return
    
    if amount > MAX_CHECK_AMOUNT:
        await query.answer(f"鉂� 袦邪泻褋懈屑邪谢褜薪邪褟 褋褍屑屑邪: {format_number(MAX_CHECK_AMOUNT)} Vscoin")
        return
    
    if amount > user_data['balance']:
        await query.answer(f"鉂� 袧械写芯褋褌邪褌芯褔薪芯 褋褉械写褋褌胁! 袛芯褋褌褍锌薪芯: {format_number(user_data['balance'])} Vscoin")
        return
    
    # 小芯褏褉邪薪褟械屑 褋褍屑屑褍 胁 context
    if f'check_create_{user.id}' not in context.user_data:
        context.user_data[f'check_create_{user.id}'] = {}
    
    context.user_data[f'check_create_{user.id}']['amount'] = amount
    
    # 袪邪褋褋褔懈褌褘胁邪械屑 屑邪泻褋懈屑邪谢褜薪芯械 泻芯谢懈褔械褋褌胁芯 邪泻褌懈胁邪褑懈泄
    max_activations_by_limit = 1000000 // amount
    max_activations_by_balance = user_data['balance'] // amount
    max_activations = min(max_activations_by_limit, max_activations_by_balance)
    
    if max_activations < 1:
        await query.answer("鉂� 袧械写芯褋褌邪褌芯褔薪芯 褋褉械写褋褌胁 写谢褟 褋芯蟹写邪薪懈褟 褔械泻邪")
        return
    
    # 袣薪芯锌泻懈 写谢褟 胁褘斜芯褉邪 泻芯谢懈褔械褋褌胁邪 邪泻褌懈胁邪褑懈泄
    keyboard = []
    
    # 袛胁械 泻薪芯锌泻懈: 屑懈薪懈屑褍屑 懈 屑邪泻褋懈屑褍屑
    keyboard.append([
        InlineKeyboardButton(
            f"1 邪泻褌懈胁邪褑懈褟 = {format_number(amount)} Vscoin", 
            callback_data="check_act_min"
        )
    ])
    
    keyboard.append([
        InlineKeyboardButton(
            f"{max_activations} 邪泻褌懈胁邪褑懈泄 = {format_number(amount * max_activations)} Vscoin", 
            callback_data="check_act_max"
        )
    ])
    
    keyboard.append([InlineKeyboardButton("馃敊 袧邪蟹邪写", callback_data="check_create")])
    
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    await query.edit_message_text(
        f"馃敇 <b>袙蝎袘袝袪袠 袣袨袥袠效袝小孝袙袨 袗袣孝袠袙袗笑袠袡</b>\n"
        f"路路路路路路路路路路路路路路路路路路路路路\n"
        f"馃挵 <b>小褍屑屑邪 蟹邪 邪泻褌懈胁邪褑懈褞:</b> {format_number(amount)} Vscoin\n"
        f"馃挸 <b>袙邪褕 斜邪谢邪薪褋:</b> {format_number(user_data['balance'])} Vscoin\n"
        f"馃М <b>袦邪泻褋. 邪泻褌懈胁邪褑懈泄:</b> {max_activations}\n"
        f"鈩癸笍 <i>袨谐褉邪薪懈褔械薪懈械: 屑邪泻褋懈屑邪谢褜薪邪褟 芯斜褖邪褟 褋褍屑屑邪 胁褋械褏 邪泻褌懈胁邪褑懈泄 = 1,000,000 VsCoin</i>\n\n"
        f"袙褘斜械褉懈褌械 泻芯谢懈褔械褋褌胁芯 邪泻褌懈胁邪褑懈泄:",
        parse_mode=ParseMode.HTML,
        reply_markup=reply_markup
    )

async def create_check_final(query, context, user, amount, activations):
    """小芯蟹写邪薪懈械 褔械泻邪 锌芯褋谢械 胁褘斜芯褉邪 胁褋械褏 锌邪褉邪屑械褌褉芯胁"""
    user_data = db.get_user(user.id)
    
    # 袩褉芯胁械褉褟械屑 芯斜褖褍褞 褋褍屑屑褍
    total_amount = amount * activations
    if total_amount > 1000000:
        await query.answer(f"鉂� 袦邪泻褋懈屑邪谢褜薪邪褟 芯斜褖邪褟 褋褍屑屑邪 褔械泻邪 薪械 屑芯卸械褌 锌褉械胁褘褕邪褌褜 1,000,000 VsCoin")
        return
    
    # 袩褉芯胁械褉褟械屑 斜邪谢邪薪褋
    if user_data['balance'] < total_amount:
        await query.answer(f"鉂� 袧械写芯褋褌邪褌芯褔薪芯 褋褉械写褋褌胁! 袧褍卸薪芯: {format_number(total_amount)} Vscoin")
        return
    
    # 小芯蟹写邪械屑 褔械泻
    check_id, message = db.create_check(user.id, amount, activations)
    
    if not check_id:
        await query.answer(f"鉂� {message}")
        return
    
    # 袩芯谢褍褔邪械屑 写邪薪薪褘械 褋芯蟹写邪薪薪芯谐芯 褔械泻邪
    check_data = db.get_check(check_id)
    
    # 肖芯褉屑懈褉褍械屑 褋褋褘谢泻褍 褋 薪芯胁褘屑 褎芯褉屑邪褌芯屑
    check_link = f"https://t.me/vsmines_bot?start=check_{check_data['id']}"
    short_id = check_data['id'][:8]
    
    # 肖芯褉屑懈褉褍械屑 褋芯芯斜褖械薪懈械
    check_text = (
        f"鉁� <b>效袝袣 #{short_id} 小袨袟袛袗袧!</b>\n"
        f"路路路路路路路路路路路路路路路路路路路路路\n"
        f"馃挵 <b>小褍屑屑邪 蟹邪 邪泻褌懈胁邪褑懈褞:</b> {format_number(amount)} Vscoin\n"
        f"馃敇 <b>袣芯谢懈褔械褋褌胁芯 邪泻褌懈胁邪褑懈泄:</b> {activations}\n"
        f"馃М <b>袨斜褖邪褟 褋褍屑屑邪:</b> {format_number(total_amount)} Vscoin\n"
        f"馃搮 <b>小芯蟹写邪薪:</b> {check_data['created_date']}\n\n"
        f"馃敆 <b>小褋褘谢泻邪 薪邪 褔械泻:</b>\n"
        f"<code>{check_link}</code>\n\n"
        f"鈩癸笍 袨褌锌褉邪胁褜褌械 褝褌褍 褋褋褘谢泻褍 写褉褍蟹褜褟屑.\n"
        f"袣邪卸写褘泄 屑芯卸械褌 邪泻褌懈胁懈褉芯胁邪褌褜 褔械泻 褌芯谢褜泻芯 1 褉邪蟹."
    )
    
    # 袣薪芯锌泻懈 褍锌褉邪胁谢械薪懈褟 褔械泻芯屑
    keyboard = [
        [InlineKeyboardButton("馃搵 小泻芯锌懈褉芯胁邪褌褜 褋褋褘谢泻褍", callback_data=f"check_copy_{check_id}")],
        [InlineKeyboardButton("鉁忥笍 校锌褉邪胁谢械薪懈械 褔械泻芯屑", callback_data=f"check_manage_{check_id}")],
        [InlineKeyboardButton("馃敊 袙 屑械薪褞", callback_data="check_back")]
    ]
    
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    await query.edit_message_text(check_text, parse_mode=ParseMode.HTML, reply_markup=reply_markup)

async def show_user_checks_menu(query, user):
    """袩芯泻邪蟹邪褌褜 屑械薪褞 褔械泻芯胁 锌芯谢褜蟹芯胁邪褌械谢褟"""
    user_checks = db.get_user_checks(user.id)
    
    if not user_checks:
        keyboard = [[InlineKeyboardButton("馃敊 袧邪蟹邪写", callback_data="check_back")]]
        reply_markup = InlineKeyboardMarkup(keyboard)
        
        await query.edit_message_text(
            "馃摥 <b>校 胁邪褋 锌芯泻邪 薪械褌 邪泻褌懈胁薪褘褏 褔械泻芯胁</b>\n"
            "小芯蟹写邪泄褌械 锌械褉胁褘泄 褔械泻 褔械褉械蟹 屑械薪褞!",
            parse_mode=ParseMode.HTML,
            reply_markup=reply_markup
        )
        return
    
    text = "馃搵 <b>袙袗楔袠 袗袣孝袠袙袧蝎袝 效袝袣袠</b>\n\n"
    
    for check_id, check_data in user_checks[:10]:
        short_id = check_data['id'][:8]
        full_link = f"https://t.me/vsmines_bot?start=check_{check_data['id']}"
        
        text += (
            f"馃Ь <b>效械泻 #{short_id}</b>\n"
            f"馃挵 小褍屑屑邪: {format_number(check_data['amount'])} Vscoin\n"
            f"馃敇 袗泻褌懈胁邪褑懈泄: {check_data['used_activations']}/{check_data['total_activations']}\n"
        )
        
        if check_data.get('description'):
            text += f"馃摑 袨锌懈褋邪薪懈械: {check_data['description'][:30]}...\n"
        
        if check_data.get('password'):
            text += f"馃攼 袟邪褖懈褖械薪 锌邪褉芯谢械屑\n"
        
        # 袩芯泻邪蟹褘胁邪械屑 褌芯谢褜泻芯 泻芯褉芯褌泻褍褞 褋褋褘谢泻褍
        text += f"馃敆 小褋褘谢泻邪: <code>{full_link}</code>\n\n"
    
    if len(user_checks) > 10:
        text += f"馃搫 ... 懈 械褖械 {len(user_checks) - 10} 褔械泻芯胁\n\n"
    
    keyboard = [
        [InlineKeyboardButton("馃敊 袧邪蟹邪写", callback_data="check_back")]
    ]
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    await query.edit_message_text(text, parse_mode=ParseMode.HTML, reply_markup=reply_markup, disable_web_page_preview=True)

async def show_check_manage_menu(query, user, check_id):
    """袩芯泻邪蟹邪褌褜 屑械薪褞 褍锌褉邪胁谢械薪懈褟 褔械泻芯屑"""
    check_data = db.get_check(check_id)
    
    if not check_data:
        await query.answer("鉂� 效械泻 薪械 薪邪泄写械薪")
        return
    
    if check_data['creator_id'] != user.id:
        await query.answer("鉂� 袙褘 薪械 褟胁谢褟械褌械褋褜 褋芯蟹写邪褌械谢械屑 褝褌芯谐芯 褔械泻邪")
        return
    
    short_id = check_data['id'][:8]
    check_link = f"https://t.me/vsmines_bot?start=check_{check_data['id']}"
    
    text = (
        f"鈿欙笍 <b>校袩袪袗袙袥袝袧袠袝 效袝袣袨袦 #{short_id}</b>\n"
        f"路路路路路路路路路路路路路路路路路路路路路\n"
        f"馃挵 <b>小褍屑屑邪:</b> {format_number(check_data['amount'])} Vscoin\n"
        f"馃敇 <b>袗泻褌懈胁邪褑懈泄:</b> {check_data['used_activations']}/{check_data['total_activations']}\n"
    )
    
    if check_data.get('description'):
        text += f"馃摑 <b>袨锌懈褋邪薪懈械:</b> {check_data['description']}\n"
    else:
        text += f"馃摑 <b>袨锌懈褋邪薪懈械:</b> 薪械褌\n"
    
    if check_data.get('password'):
        text += f"馃攼 <b>袩邪褉芯谢褜:</b> 褍褋褌邪薪芯胁谢械薪\n"
    else:
        text += f"馃攼 <b>袩邪褉芯谢褜:</b> 薪械褌\n"
    
    text += f"馃敆 <b>小褋褘谢泻邪:</b>\n<code>{check_link}</code>\n\n"
    text += "袙褘斜械褉懈褌械 写械泄褋褌胁懈械:"
    
    keyboard = [
        [InlineKeyboardButton("馃摑 袠蟹屑械薪懈褌褜 芯锌懈褋邪薪懈械", callback_data=f"check_setdesc_{check_data['id']}")],
        [InlineKeyboardButton("馃攼 校褋褌邪薪芯胁懈褌褜 锌邪褉芯谢褜", callback_data=f"check_setpass_{check_data['id']}")],
        [InlineKeyboardButton("馃搵 小泻芯锌懈褉芯胁邪褌褜 褋褋褘谢泻褍", callback_data=f"check_copy_{check_data['id']}")],
        [InlineKeyboardButton("馃棏 校写邪谢懈褌褜 褔械泻", callback_data=f"check_delete_{check_data['id']}")],
        [InlineKeyboardButton("馃敊 袧邪蟹邪写", callback_data="check_my")]
    ]
    
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    await query.edit_message_text(text, parse_mode=ParseMode.HTML, reply_markup=reply_markup)

# ============ 袨袘袪袗袘袨孝效袠袣 孝袝袣小孝袨袙蝎啸 小袨袨袘些袝袧袠袡 袛袥携 效袝袣袨袙 ============

async def handle_check_text(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """袨斜褉邪斜芯褌褔懈泻 褌械泻褋褌芯胁褘褏 褋芯芯斜褖械薪懈泄 写谢褟 褔械泻芯胁"""
    user = update.effective_user
    text = update.message.text
    
    # 袨斜褉邪斜芯褌泻邪 芯褌屑械薪褘
    if text.lower() == '/cancel':
        for key in list(context.user_data.keys()):
            if key.startswith(f'check_') and (f'_{user.id}' in key or key.endswith(str(user.id))):
                del context.user_data[key]
        
        await update.message.reply_text("鉂� 袛械泄褋褌胁懈械 芯褌屑械薪械薪芯")
        return
    
    # 袨斜褉邪斜芯褌泻邪 胁胁芯写邪 褋褍屑屑褘 褔械泻邪
    if context.user_data.get(f'check_input_{user.id}') == 'amount':
        try:
            amount = parse_bet(text)
            
            if amount < MIN_CHECK_AMOUNT:
                await update.message.reply_text(f"鉂� 袦懈薪懈屑邪谢褜薪邪褟 褋褍屑屑邪: {MIN_CHECK_AMOUNT} VsCoin")
                return
            
            if amount > MAX_CHECK_AMOUNT:
                await update.message.reply_text(f"鉂� 袦邪泻褋懈屑邪谢褜薪邪褟 褋褍屑屑邪: {format_number(MAX_CHECK_AMOUNT)} VsCoin")
                return
            
            user_data = db.get_user(user.id)
            if amount > user_data['balance']:
                await update.message.reply_text(f"鉂� 袧械写芯褋褌邪褌芯褔薪芯 褋褉械写褋褌胁! 袛芯褋褌褍锌薪芯: {format_number(user_data['balance'])}")
                return
            
            # 袩褉芯写芯谢卸邪械屑 锌褉芯褑械褋褋 褋芯蟹写邪薪懈褟 褔械泻邪
            await process_check_amount_message(update, context, user, amount)
            
        except ValueError:
            await update.message.reply_text("鉂� 袧械胁械褉薪褘泄 褎芯褉屑邪褌 褋褍屑屑褘! 袠褋锌芯谢褜蟹褍泄褌械 褔懈褋谢芯 懈谢懈 薪邪锌褉懈屑械褉: 100, 1泻, 1.5泻")
        return
    
    # 袨斜褉邪斜芯褌泻邪 胁胁芯写邪 锌邪褉芯谢褟 写谢褟 褔械泻邪
    elif context.user_data.get(f'check_input_{user.id}') == 'password':
        check_id = context.user_data.get(f'check_setpass_{user.id}')
        
        if check_id:
            password = text.strip()
            
            if password == '0':
                # 校写邪谢械薪懈械 锌邪褉芯谢褟
                db.set_check_password(check_id, None)
                await update.message.reply_text("鉁� 袩邪褉芯谢褜 褍写邪谢械薪 褋 褔械泻邪")
            elif 4 <= len(password) <= 20:
                # 校褋褌邪薪芯胁泻邪 锌邪褉芯谢褟
                db.set_check_password(check_id, password)
                await update.message.reply_text("鉁� 袩邪褉芯谢褜 褍褋锌械褕薪芯 褍褋褌邪薪芯胁谢械薪 写谢褟 褔械泻邪")
            else:
                await update.message.reply_text("鉂� 袩邪褉芯谢褜 写芯谢卸械薪 褋芯写械褉卸邪褌褜 芯褌 4 写芯 20 褋懈屑胁芯谢芯胁")
                return
        
        # 袨褔懈褖邪械屑 泻芯薪褌械泻褋褌
        for key in [f'check_input_{user.id}', f'check_setpass_{user.id}']:
            if key in context.user_data:
                del context.user_data[key]
        
        return
    
    # 袨斜褉邪斜芯褌泻邪 胁胁芯写邪 芯锌懈褋邪薪懈褟 写谢褟 褔械泻邪
    elif context.user_data.get(f'check_input_{user.id}') == 'description':
        check_id = context.user_data.get(f'check_setdesc_{user.id}')
        
        if check_id:
            description = text.strip()
            
            if description == '0':
                # 校写邪谢械薪懈械 芯锌懈褋邪薪懈褟
                db.set_check_description(check_id, None)
                await update.message.reply_text("鉁� 袨锌懈褋邪薪懈械 褍写邪谢械薪芯 褋 褔械泻邪")
            elif len(description) <= 100:
                # 校褋褌邪薪芯胁泻邪 芯锌懈褋邪薪懈褟
                db.set_check_description(check_id, description)
                await update.message.reply_text("鉁� 袨锌懈褋邪薪懈械 褍褋锌械褕薪芯 褍褋褌邪薪芯胁谢械薪芯 写谢褟 褔械泻邪")
            else:
                await update.message.reply_text("鉂� 袨锌懈褋邪薪懈械 薪械 写芯谢卸薪芯 锌褉械胁褘褕邪褌褜 100 褋懈屑胁芯谢芯胁")
                return
        
        # 袨褔懈褖邪械屑 泻芯薪褌械泻褋褌
        for key in [f'check_input_{user.id}', f'check_setdesc_{user.id}']:
            if key in context.user_data:
                del context.user_data[key]
        
        return

async def process_check_amount_message(update: Update, context: ContextTypes.DEFAULT_TYPE, user, amount):
    """袨斜褉邪斜芯褌泻邪 褋褍屑屑褘 褔械泻邪 懈蟹 褌械泻褋褌芯胁芯谐芯 褋芯芯斜褖械薪懈褟"""
    user_data = db.get_user(user.id)
    
    # 小芯褏褉邪薪褟械屑 褋褍屑屑褍 胁 context
    if f'check_create_{user.id}' not in context.user_data:
        context.user_data[f'check_create_{user.id}'] = {}
    
    context.user_data[f'check_create_{user.id}']['amount'] = amount
    
    # 袪邪褋褋褔懈褌褘胁邪械屑 屑邪泻褋懈屑邪谢褜薪芯械 泻芯谢懈褔械褋褌胁芯 邪泻褌懈胁邪褑懈泄
    max_activations_by_limit = 1000000 // amount
    max_activations_by_balance = user_data['balance'] // amount
    max_activations = min(max_activations_by_limit, max_activations_by_balance)
    
    if max_activations < 1:
        await update.message.reply_text("鉂� 袧械写芯褋褌邪褌芯褔薪芯 褋褉械写褋褌胁 写谢褟 褋芯蟹写邪薪懈褟 褔械泻邪")
        return
    
    # 袩芯泻邪蟹褘胁邪械屑 胁褘斜芯褉 泻芯谢懈褔械褋褌胁邪 邪泻褌懈胁邪褑懈泄
    keyboard = [
        [
            InlineKeyboardButton(
                f"1 邪泻褌懈胁邪褑懈褟", 
                callback_data="check_act_min"
            ),
            InlineKeyboardButton(
                f"{max_activations} 邪泻褌懈胁邪褑懈泄", 
                callback_data="check_act_max"
            )
        ],
        [InlineKeyboardButton("馃敊 袧邪蟹邪写", callback_data="check_create")]
    ]
    
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    await update.message.reply_text(
        f"馃敇 <b>袙蝎袘袝袪袠 袣袨袥袠效袝小孝袙袨 袗袣孝袠袙袗笑袠袡</b>\n"
        f"路路路路路路路路路路路路路路路路路路路路路\n"
        f"馃挵 <b>小褍屑屑邪 蟹邪 邪泻褌懈胁邪褑懈褞:</b> {format_number(amount)} Vscoin\n"
        f"馃挸 <b>袙邪褕 斜邪谢邪薪褋:</b> {format_number(user_data['balance'])} Vscoin\n"
        f"馃М <b>袦邪泻褋. 邪泻褌懈胁邪褑懈泄:</b> {max_activations}\n\n"
        f"袙褘斜械褉懈褌械 泻芯谢懈褔械褋褌胁芯 邪泻褌懈胁邪褑懈泄:",
        parse_mode=ParseMode.HTML,
        reply_markup=reply_markup
    )

# ============ 袨袘袪袗袘袨孝效袠袣 袗袣孝袠袙袗笑袠袠 效袝袣袗 ============

async def handle_check_activation(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """袨斜褉邪斜芯褌褔懈泻 邪泻褌懈胁邪褑懈懈 褔械泻邪 懈蟹 /start"""
    query = update.callback_query
    user = query.from_user
    data = query.data
    
    await query.answer()
    
    if data.startswith("check_activate_"):
        check_id = data.replace("check_activate_", "")
        check_data = db.get_check(check_id)
        
        if not check_data:
            await query.edit_message_text("鉂� 效械泻 薪械 薪邪泄写械薪 懈谢懈 斜褘谢 褍写邪谢械薪")
            return
        
        # 袩褉芯胁械褉褟械屑 褋褌邪褌褍褋
        if check_data['status'] != 'active':
            await query.edit_message_text("鉂� 协褌芯褌 褔械泻 褍卸械 斜褘谢 邪泻褌懈胁懈褉芯胁邪薪 懈谢懈 褍写邪谢械薪")
            return
        
        # 袩褉芯胁械褉褟械屑, 薪械 邪泻褌懈胁懈褉芯胁邪谢 谢懈 褍卸械 锌芯谢褜蟹芯胁邪褌械谢褜
        if user.id in check_data['activated_by']:
            await query.edit_message_text("鈿狅笍 袙褘 褍卸械 邪泻褌懈胁懈褉芯胁邪谢懈 褝褌芯褌 褔械泻")
            return
        
        # 袝褋谢懈 械褋褌褜 锌邪褉芯谢褜, 蟹邪锌褉邪褕懈胁邪械屑 械谐芯
        if check_data.get('password'):
            context.user_data[f'check_activate_password_{user.id}'] = {
                'check_id': check_data['id'],
                'message_id': query.message.message_id
            }
            
            await query.edit_message_text(
                "馃攼 <b>协褌芯褌 褔械泻 蟹邪褖懈褖械薪 锌邪褉芯谢械屑</b>\n\n"
                "袙胁械写懈褌械 锌邪褉芯谢褜 写谢褟 邪泻褌懈胁邪褑懈懈 褔械泻邪:\n\n"
                "鉂� <b>袨褌屑械薪邪:</b> /cancel",
                parse_mode=ParseMode.HTML
            )
            return
        
        # 袗泻褌懈胁懈褉褍械屑 褔械泻
        success, message = db.activate_check(check_data['id'], user.id)
        
        if success:
            user_data = db.get_user(user.id)
            user_link = f'<a href="tg://user?id={user.id}">{user.full_name}</a>'
            
            await query.edit_message_text(
                f"鉁� {user_link}, 胁褘 褍褋锌械褕薪芯 邪泻褌懈胁懈褉芯胁邪谢懈 褔械泻!\n"
                f"馃挵 袩芯谢褍褔械薪芯: {format_number(check_data['amount'])} VsCoin\n"
                f"馃挸 袙邪褕 斜邪谢邪薪褋: {format_number(user_data['balance'])} VsCoin",
                parse_mode=ParseMode.HTML
            )
                
            # 袨褌锌褉邪胁谢褟械屑 褍胁械写芯屑谢械薪懈械 褋芯蟹写邪褌械谢褞 褔械泻邪, 械褋谢懈 褝褌芯 薪械 芯薪 褋邪屑
            try:
                creator_id = check_data['creator_id']
                if creator_id != user.id:
                    creator_data = db.get_user(creator_id)
                    user_name = user_data.get('username', user.full_name)
                    
                    remaining_activations = check_data['total_activations'] - check_data['used_activations']
                    notification_text = (
                        f"馃摠 <b>校袙袝袛袨袦袥袝袧袠袝 袨 效袝袣袝</b>\n"
                        f"路路路路路路路路路路路路路路路路路路路路路\n"
                        f"馃懁 <a href='tg://user?id={user.id}'>{user_name}</a> 邪泻褌懈胁懈褉芯胁邪谢 胁邪褕 褔械泻\n"
                        f"馃挵 小褍屑屑邪: {format_number(check_data['amount'])} VsCoin\n"
                        f"馃敇 袗泻褌懈胁邪褑懈泄 芯褋褌邪谢芯褋褜: {remaining_activations}/{check_data['total_activations']}"
                    )
                    
                    await context.bot.send_message(
                        chat_id=creator_id,
                        text=notification_text,
                        parse_mode=ParseMode.HTML
                    )
            except Exception as e:
                print(f"袨褕懈斜泻邪 锌褉懈 芯褌锌褉邪胁泻械 褍胁械写芯屑谢械薪懈褟 褋芯蟹写邪褌械谢褞 褔械泻邪: {e}")
                    
        else:
            await query.edit_message_text(f"鉂� {message}")
        return

# ============ 袨袘袧袨袙袥袝袧袧蝎袡 /start 袛袥携 效袝袣袨袙 ============



async def mines_game(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """校谢褍褔褕械薪薪邪褟 懈谐褉邪 胁 屑懈薪褘 褋 锌褉邪胁懈谢褜薪褘屑懈 泻芯褝褎褎懈褑懈械薪褌邪屑懈"""
    user = update.effective_user
    user_data = db.get_user(user.id)
    
    # 袩褉芯胁械褉泻邪 斜邪薪邪
    if user_data.get('banned', False):
        await update.message.reply_text("鉂� 袙褘 蟹邪斜邪薪械薪褘 懈 薪械 屑芯卸械褌械 懈谐褉邪褌褜!")
        return
    
    # 袩褉芯胁械褉泻邪 邪褉谐褍屑械薪褌芯胁
    if len(context.args) < 2:
        await update.message.reply_text(
            "馃挘 <b>袠袚袪袗 袙 袦袠袧蝎</b>\n\n"
            "馃摑 <b>肖芯褉屑邪褌:</b> <code>/mines [褋褌邪胁泻邪] [屑懈薪 1-6]</code>\n\n"
            "馃幆 <b>袩褉懈屑械褉褘:</b>\n"
            "<code>/mines 100 3</code>\n"
            "<code>/mines 500 1</code>\n\n"
            "馃挵 <b>袦薪芯卸懈褌械谢懈:</b>\n"
            "1 屑懈薪邪: 1.05鈫�1.10鈫�1.15...\n"
            "2 屑懈薪褘: 1.05鈫�1.15鈫�1.26...\n"
            "3 屑懈薪褘: 1.10鈫�1.26鈫�1.45...\n"
            "4 屑懈薪褘: 1.15鈫�1.39鈫�1.68...\n"
            "5 屑懈薪: 1.21鈫�1.53鈫�1.96...\n"
            "6 屑懈薪: 1.28鈫�1.70鈫�2.30...",
            parse_mode=ParseMode.HTML
        )
        return
    
    try:
        bet = parse_bet(context.args[0], user_data['balance'])
        mines_count = int(context.args[1])
    except:
        await update.message.reply_text("鉂� 袧械胁械褉薪褘泄 褎芯褉屑邪褌! 袩褉懈屑械褉: /mines 100 3")
        return
    
    # 袩褉芯胁械褉泻懈
    if mines_count < 1 or mines_count > 6:
        await update.message.reply_text("鉂� 袣芯谢懈褔械褋褌胁芯 屑懈薪: 1-6!")
        return
    
    if bet <= 0:
        await update.message.reply_text("鉂� 小褌邪胁泻邪 写芯谢卸薪邪 斜褘褌褜 > 0!")
        return
    
    if user_data['balance'] < bet:
        await update.message.reply_text(f"鉂� 袧械写芯褋褌邪褌芯褔薪芯! 袘邪谢邪薪褋: {format_number(user_data['balance'])} Vscoin")
        return
    
    # 小锌懈褋褘胁邪械屑 褋褌邪胁泻褍
    user_data['balance'] -= bet
    db.update_user(user.id, user_data)
    
    # 小芯蟹写邪械屑 锌芯谢械 5x5
    field = [['鉂�' for _ in range(5)] for _ in range(5)]
    
    # 袪邪蟹屑械褖邪械屑 屑懈薪褘
    mines_positions = []
    while len(mines_positions) < mines_count:
        pos = (random.randint(0, 4), random.randint(0, 4))
        if pos not in mines_positions:
            mines_positions.append(pos)
    
    # 袛邪薪薪褘械 懈谐褉褘
    game_data = {
        'type': 'mines',
        'bet': bet,
        'mines_count': mines_count,
        'mines_positions': mines_positions,
        'opened_cells': [],
        'multipliers': MINE_MULTIPLIERS[mines_count],
        'current_step': 0,
        'current_multiplier': 1.0
    }
    
    # 小芯褏褉邪薪褟械屑 懈谐褉褍
    user_data['active_game'] = game_data
    db.update_user(user.id, user_data)
    
    # 小芯蟹写邪械屑 泻谢邪胁懈邪褌褍褉褍
    keyboard = []
    for i in range(5):
        row = []
        for j in range(5):
            row.append(InlineKeyboardButton(field[i][j], callback_data=f"mines_{i}_{j}"))
        keyboard.append(row)
    
    keyboard.append([
        InlineKeyboardButton("馃挵 袟邪斜褉邪褌褜", callback_data="mines_cashout"),
        InlineKeyboardButton("鉂� 袨褌屑械薪邪", callback_data="mines_cancel")
    ])
    
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    # 袨褌锌褉邪胁谢褟械屑 薪邪褔邪谢褜薪芯械 褋芯芯斜褖械薪懈械
    win_amount = int(bet * game_data['current_multiplier'])
    
    message_text = (
        f"<a href='tg://user?id={user.id}'>{user.full_name}</a> 袠谐褉邪 薪邪褔邪谢邪褋褜!\n"
        f"路路路路路路路路路路路路路路路路路路路路路\n"
        f"小褌邪胁泻邪: {format_number(bet)} Vscoin\n"
        f"袦懈薪: {mines_count}馃挘\n\n"
        f"馃挵 袦芯卸薪芯 蟹邪斜褉邪褌褜: {format_number(win_amount)} Vscoin"
    )
    
    await update.message.reply_text(
        message_text,
        parse_mode=ParseMode.HTML,
        reply_markup=reply_markup
    )

async def mines_callback(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """袨斜褉邪斜芯褌褔懈泻 懈谐褉褘 胁 屑懈薪褘"""
    query = update.callback_query
    user = query.from_user
    user_data = db.get_user(user.id)
    
    if not user_data.get('active_game') or user_data['active_game'].get('type') != 'mines':
        await query.answer("鉂� 袧械褌 邪泻褌懈胁薪芯泄 懈谐褉褘")
        return
    
    game_data = user_data['active_game']
    
    # 袨褌屑械薪邪 懈谐褉褘
    if query.data == "mines_cancel":
        user_data['balance'] += game_data['bet']
        user_data['active_game'] = None
        db.update_user(user.id, user_data)
        
        await query.edit_message_text("鉂� 袠谐褉邪 芯褌屑械薪械薪邪. 小褌邪胁泻邪 胁芯蟹胁褉邪褖械薪邪.")
        return
    
    # 袟邪斜褉邪褌褜 胁褘懈谐褉褘褕
    if query.data == "mines_cashout":
        if game_data['current_step'] == 0:
            await query.answer("鉂� 小薪邪褔邪谢邪 芯褌泻褉芯泄褌械 褏芯褌褟 斜褘 芯写薪褍 泻谢械褌泻褍!")
            return
            
        win_amount = int(game_data['bet'] * game_data['current_multiplier'])
        user_data['balance'] += win_amount
        user_data['games_played'] += 1
        user_data['wins'] += 1
        user_data['won_amount'] += win_amount
        
        # 袩芯泻邪蟹褘胁邪械屑 锌芯谢械 褋 褉械蟹褍谢褜褌邪褌芯屑
        keyboard = []
        for i in range(5):
            row = []
            for j in range(5):
                if (i, j) in game_data['mines_positions']:
                    row.append(InlineKeyboardButton('馃挘', callback_data="mines_finished"))
                elif (i, j) in game_data['opened_cells']:
                    row.append(InlineKeyboardButton('馃拵', callback_data="mines_finished"))
                else:
                    row.append(InlineKeyboardButton('鉂�', callback_data="mines_finished"))
            keyboard.append(row)
        
        keyboard.append([InlineKeyboardButton("鉁� 袠谐褉邪 蟹邪胁械褉褕械薪邪", callback_data="mines_finished")])
        reply_markup = InlineKeyboardMarkup(keyboard)
        
        message_text = (
            f"<a href='tg://user?id={user.id}'>{user.full_name}</a> 袩芯斜械写邪!\n"
            f"路路路路路路路路路路路路路路路路路路路路路\n"
            f"小褌邪胁泻邪: {format_number(game_data['bet'])} Vscoin\n"
            f"袦懈薪: {game_data['mines_count']}馃挘\n"
            f"袨褌泻褉褘褌芯 褟褔械械泻: {len(game_data['opened_cells'])}\n"
            f"馃挵 袙褘懈谐褉褘褕: {format_number(win_amount)} Vscoin"
        )
        
        user_data['active_game'] = None
        db.update_user(user.id, user_data)
        
        await query.edit_message_text(
            message_text,
            parse_mode=ParseMode.HTML,
            reply_markup=reply_markup
        )
        return
    
    # 袨褌泻褉褘褌懈械 泻谢械褌泻懈
    if query.data.startswith("mines_"):
        parts = query.data.split('_')
        i, j = int(parts[1]), int(parts[2])
        
        # 袩褉芯胁械褉泻邪
        if (i, j) in game_data['opened_cells']:
            await query.answer("协褌邪 泻谢械褌泻邪 褍卸械 芯褌泻褉褘褌邪!")
            return
        
        # 袩褉芯胁械褉泻邪 薪邪 屑懈薪褍
        if (i, j) in game_data['mines_positions']:
            # 袩袪袨袠袚袪蝎楔
            user_data['games_played'] += 1
            user_data['losses'] += 1
            user_data['lost_amount'] += game_data['bet']
            
            # 袩芯泻邪蟹褘胁邪械屑 锌芯谢械 褋 屑懈薪芯泄
            keyboard = []
            for x in range(5):
                row = []
                for y in range(5):
                    if (x, y) == (i, j):
                        row.append(InlineKeyboardButton('馃挜', callback_data="mines_finished"))
                    elif (x, y) in game_data['mines_positions']:
                        row.append(InlineKeyboardButton('馃挘', callback_data="mines_finished"))
                    elif (x, y) in game_data['opened_cells']:
                        row.append(InlineKeyboardButton('馃拵', callback_data="mines_finished"))
                    else:
                        row.append(InlineKeyboardButton('?', callback_data="mines_finished"))
                keyboard.append(row)
            
            keyboard.append([InlineKeyboardButton("馃挜 袠谐褉邪 蟹邪胁械褉褕械薪邪", callback_data="mines_finished")])
            reply_markup = InlineKeyboardMarkup(keyboard)
            
            message_text = (
                f"<a href='tg://user?id={user.id}'>{user.full_name}</a> 袩褉芯懈谐褉褘褕!\n"
                f"路路路路路路路路路路路路路路路路路路路路路\n"
                f"小褌邪胁泻邪: {format_number(game_data['bet'])} Vscoin\n"
                f"袦懈薪: {game_data['mines_count']}馃挘\n"
                f"袨褌泻褉褘褌芯 褟褔械械泻: {len(game_data['opened_cells'])}\n"
                f"馃捀 袩褉芯懈谐褉褘褕: {format_number(game_data['bet'])} Vscoin"
            )
            
            user_data['active_game'] = None
            db.update_user(user.id, user_data)
            
            await query.edit_message_text(
                message_text,
                parse_mode=ParseMode.HTML,
                reply_markup=reply_markup
            )
            return
        
        # 校小袩袝楔袧袨袝 袨孝袣袪蝎孝袠袝
        game_data['opened_cells'].append((i, j))
        game_data['current_step'] += 1
        
        # 袩芯谢褍褔邪械屑 褌械泻褍褖懈泄 屑薪芯卸懈褌械谢褜
        if game_data['current_step'] <= len(game_data['multipliers']):
            game_data['current_multiplier'] = game_data['multipliers'][game_data['current_step'] - 1]
        else:
            # 袝褋谢懈 褕邪谐芯胁 斜芯谢褜褕械 褔械屑 胁 褋锌懈褋泻械, 锌褉芯写芯谢卸邪械屑 褍胁械谢懈褔懈胁邪褌褜 锌芯 锌芯褋谢械写薪械屑褍 褕邪谐褍
            last_mult = game_data['multipliers'][-1]
            increase = (last_mult - game_data['multipliers'][-2]) / game_data['multipliers'][-2]
            game_data['current_multiplier'] = last_mult * (1 + increase) ** (game_data['current_step'] - len(game_data['multipliers']))
        
        # 袨斜薪芯胁谢褟械屑 懈谐褉褍
        user_data['active_game'] = game_data
        db.update_user(user.id, user_data)
        
        # 袨斜薪芯胁谢褟械屑 泻谢邪胁懈邪褌褍褉褍
        keyboard = []
        for x in range(5):
            row = []
            for y in range(5):
                if (x, y) in game_data['opened_cells']:
                    row.append(InlineKeyboardButton('馃拵', callback_data=f"mines_{x}_{y}"))
                else:
                    row.append(InlineKeyboardButton('鉂�', callback_data=f"mines_{x}_{y}"))
            keyboard.append(row)
        
        win_amount = int(game_data['bet'] * game_data['current_multiplier'])
        keyboard.append([
            InlineKeyboardButton("馃挵 袟邪斜褉邪褌褜", callback_data="mines_cashout"),
            InlineKeyboardButton("鉂� 袨褌屑械薪邪", callback_data="mines_cancel")
        ])
        
        reply_markup = InlineKeyboardMarkup(keyboard)
        
        message_text = (
            f"<a href='tg://user?id={user.id}'>{user.full_name}</a> 袠谐褉邪 锌褉芯写芯谢卸邪械褌褋褟!\n"
            f"路路路路路路路路路路路路路路路路路路路路路\n"
            f"小褌邪胁泻邪: {format_number(game_data['bet'])} Vscoin\n"
            f"袦懈薪: {game_data['mines_count']}馃挘\n"
            f"袨褌泻褉褘褌芯 褟褔械械泻: {len(game_data['opened_cells'])}\n"
            f"馃挵 袦芯卸薪芯 蟹邪斜褉邪褌褜: {format_number(win_amount)} Vscoin"
        )
        
        await query.edit_message_text(
            message_text,
            parse_mode=ParseMode.HTML,
            reply_markup=reply_markup
        )
    
    await query.answer()

async def mines_finished_callback(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """袣芯谢斜褝泻 写谢褟 蟹邪胁械褉褕械薪薪芯泄 懈谐褉褘"""
    query = update.callback_query
    await query.answer("袠谐褉邪 蟹邪胁械褉褕械薪邪!")

# 袨斜薪芯胁谢械薪薪邪褟 褎褍薪泻褑懈褟 football_game
async def football_game(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """袠谐褉邪 胁 褎褍褌斜芯谢 褋 锌褉芯褎械褋褋懈芯薪邪谢褜薪褘屑 褎芯褉屑邪褌懈褉芯胁邪薪懈械屑"""
    user = update.effective_user
    user_data = db.get_user(user.id)
    original_msg_id = update.message.message_id

    # 袩褉芯胁械褉泻懈
    if user_data.get('banned', False):
        await update.message.reply_text("鉂� 袙褘 蟹邪斜邪薪械薪褘!", reply_to_message_id=original_msg_id)
        return
    if len(context.args) < 1:
        await update.message.reply_text("袠褋锌芯谢褜蟹芯胁邪薪懈械: /褎褍褌斜芯谢 [褋褌邪胁泻邪] (谐芯谢/屑懈屑芯)", reply_to_message_id=original_msg_id)
        return
    
    try:
        bet = parse_bet(context.args[0], user_data['balance'])
        if bet <= 0 or user_data['balance'] < bet:
            await update.message.reply_text(f"鉂� 袨褕懈斜泻邪 褋褌邪胁泻懈! 袛芯褋褌褍锌薪芯: {format_number(user_data['balance'])}", reply_to_message_id=original_msg_id)
            return
    except:
        await update.message.reply_text("鉂� 袠褋锌芯谢褜蟹褍泄褌械: /褎褍褌斜芯谢 100", reply_to_message_id=original_msg_id)
        return

    # 袨斜褉邪斜芯褌泻邪 锌褉褟屑芯谐芯 胁褘斜芯褉邪
    user_choice = None
    if len(context.args) >= 2:
        choice = context.args[1].lower()
        if choice in ['谐芯谢', 'goal', '谐', 'g']:
            user_choice = "goal"
        elif choice in ['屑懈屑芯', 'miss', '屑', 'm']:
            user_choice = "miss"

    # 袝褋谢懈 胁褘斜芯褉 褍泻邪蟹邪薪 鈥� 褋褉邪蟹褍 蟹邪锌褍褋泻邪械屑 懈谐褉褍
    if user_choice:
        await process_football_final(update, context, user, user_data, bet, user_choice, original_msg_id)
        return

    # 袝褋谢懈 胁褘斜芯褉 薪械 褍泻邪蟹邪薪 鈥� 锌芯泻邪蟹褘胁邪械屑 泻薪芯锌泻懈
    game_data_key = f'fb_{user.id}_{update.message.chat_id}_{original_msg_id}'
    context.user_data[game_data_key] = {
        'bet': bet,
        'original_msg_id': original_msg_id,
        'user_id': user.id
    }

    keyboard = [
        [InlineKeyboardButton("鈿� 袚芯谢 (脳1.6)", callback_data=f"fb_choice_goal_{game_data_key}"),
         InlineKeyboardButton("鉂� 袦懈屑芯 (脳2.25)", callback_data=f"fb_choice_miss_{game_data_key}")]
    ]
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    # 小懈薪懈泄 薪懈泻 懈谐褉芯泻邪 (褋褋褘谢泻邪 薪邪 锌褉芯褎懈谢褜)
    user_link = f'<a href="tg://user?id={user.id}">{user.full_name}</a>'
    
    await update.message.reply_text(
        f"{user_link}\n"
        f"鈿� 肖褍褌斜芯谢 路 胁褘斜械褉懈 懈褋褏芯写!\n"
        f"路路路路路路路路路路路路路路路路路路路路路\n"
        f"馃捀 小褌邪胁泻邪: {format_number(bet)} Vscoin",
        parse_mode=ParseMode.HTML,
        reply_markup=reply_markup,
        reply_to_message_id=original_msg_id,
        disable_web_page_preview=True
    )

async def process_football_final(update, context, user, user_data, bet, user_choice, original_msg_id):
    """肖懈薪邪谢褜薪邪褟 芯斜褉邪斜芯褌泻邪 褎褍褌斜芯谢邪"""
    # 小锌懈褋褘胁邪械屑 褋褌邪胁泻褍
    user_data['balance'] -= bet
    db.update_user(user.id, user_data)

    # 袨褌锌褉邪胁谢褟械屑 邪薪懈屑邪褑懈褞
    animation_msg = await context.bot.send_dice(
        chat_id=update.effective_chat.id,
        emoji="鈿�",
        reply_to_message_id=original_msg_id
    )
    await asyncio.sleep(3)

    # 袨锌褉械写械谢褟械屑 褉械蟹褍谢褜褌邪褌 (1-2 = 屑懈屑芯, 3-4-5 = 谐芯谢)
    dice_value = animation_msg.dice.value
    is_actual_goal = (dice_value in [3, 4, 5])
    actual_result_text = "谐芯谢" if is_actual_goal else "屑懈屑芯"
    
    choice_text = "谐芯谢" if user_choice == "goal" else "屑懈屑芯"
    
    # 袨锌褉械写械谢褟械屑 锌芯斜械写懈谢 谢懈 懈谐褉芯泻
    player_wins = (user_choice == "goal") == is_actual_goal

    # 小懈薪懈泄 薪懈泻 懈谐褉芯泻邪 (褋褋褘谢泻邪 薪邪 锌褉芯褎懈谢褜)
    user_link = f'<a href="tg://user?id={user.id}">{user.full_name}</a>'
    
    if player_wins:
        multiplier = 1.6 if user_choice == "goal" else 2.25
        win_amount = int(bet * multiplier)
        user_data['balance'] += win_amount
        user_data['games_played'] += 1
        user_data['wins'] += 1
        user_data['won_amount'] += win_amount

        result_message = (
            f"{user_link}\n"
            f"馃敟 肖褍褌斜芯谢 路 袩芯斜械写邪! 鉁匼n"
            f"路路路路路路路路路路路路路路路路路路路路路\n"
            f"馃捀 小褌邪胁泻邪: {format_number(bet)} Vscoin\n"
            f"馃幉 袙褘斜褉邪薪芯: {choice_text}\n"
            f"馃挵 袙褘懈谐褉褘褕: 脳{multiplier} / {format_number(win_amount)} Vscoin\n"
            f"路路路路路路路路路路路路\n"
            f"鈿★笍 袠褌芯谐: <code>{actual_result_text}</code>"
        )
    else:
        user_data['games_played'] += 1
        user_data['losses'] += 1
        user_data['lost_amount'] += bet

        result_message = (
            f"{user_link}\n"
            f"馃挜 肖褍褌斜芯谢 路 袩褉芯懈谐褉褘褕!\n"
            f"路路路路路路路路路路路路路路路路路路路路路\n"
            f"馃捀 小褌邪胁泻邪: {format_number(bet)} Vscoin\n"
            f"馃幉 袙褘斜褉邪薪芯: {choice_text}\n"
            f"路路路路路路路路路路路路\n"
            f"鈿★笍 袠褌芯谐: <code>{actual_result_text}</code>"
        )

    # 小芯褏褉邪薪褟械屑 褉械蟹褍谢褜褌邪褌
    db.update_user(user.id, user_data)
    await context.bot.send_message(
        chat_id=update.effective_chat.id,
        text=result_message,
        parse_mode=ParseMode.HTML,
        reply_to_message_id=original_msg_id,
        disable_web_page_preview=True
    )

async def football_callback(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """袨斜褉邪斜芯褌褔懈泻 泻薪芯锌芯泻 褎褍褌斜芯谢邪"""
    query = update.callback_query
    await query.answer()

    user = query.from_user
    user_data = db.get_user(user.id)

    # 袩邪褉褋懈屑 写邪薪薪褘械
    data_parts = query.data.split('_')
    user_choice = data_parts[2]  # 'goal' 懈谢懈 'miss'
    game_data_key = '_'.join(data_parts[3:])

    # 袩褉芯胁械褉褟械屑 写邪薪薪褘械 懈谐褉褘
    if game_data_key not in context.user_data:
        await query.edit_message_text("鉂� 小械褋褋懈褟 懈谐褉褘 褍褋褌邪褉械谢邪. 袧邪褔薪懈褌械 蟹邪薪芯胁芯.")
        return

    game_data = context.user_data[game_data_key]

    # 袩褉芯胁械褉褟械屑, 褋芯胁锌邪写邪械褌 谢懈 锌芯谢褜蟹芯胁邪褌械谢褜
    if game_data.get('user_id') != user.id:
        await query.answer("鉂� 协褌邪 懈谐褉邪 薪邪褔邪褌邪 写褉褍谐懈屑 锌芯谢褜蟹芯胁邪褌械谢械屑.")
        return

    bet = game_data['bet']
    original_msg_id = game_data['original_msg_id']

    # 袩褉芯胁械褉褟械屑 斜邪谢邪薪褋
    if user_data['balance'] < bet:
        await query.edit_message_text("鉂� 袧械写芯褋褌邪褌芯褔薪芯 褋褉械写褋褌胁!")
        return

    # 袟邪锌褍褋泻邪械屑 懈谐褉褍
    await process_football_final(update, context, user, user_data, bet, user_choice, original_msg_id)
    
    # 校写邪谢褟械屑 褋芯芯斜褖械薪懈械 褋 泻薪芯锌泻邪屑懈
    await query.message.delete()
    
    # 校写邪谢褟械屑 写邪薪薪褘械 懈谐褉褘
    del context.user_data[game_data_key]
async def basketball_game(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """袠谐褉邪 胁 斜邪褋泻械褌斜芯谢 褋 薪芯胁芯泄 谢芯谐懈泻芯泄: 1,2,3 = 屑懈屑芯, 4,5 = 谐芯谢"""
    user = update.effective_user
    user_data = db.get_user(user.id)
    original_msg_id = update.message.message_id

    # 袩褉芯胁械褉泻懈
    if user_data.get('banned', False):
        await update.message.reply_text("鉂� 袙褘 蟹邪斜邪薪械薪褘!", reply_to_message_id=original_msg_id)
        return
    if len(context.args) < 1:
        await update.message.reply_text("袠褋锌芯谢褜蟹芯胁邪薪懈械: /斜邪褋泻械褌斜芯谢 [褋褌邪胁泻邪] (谐芯谢/屑懈屑芯)", reply_to_message_id=original_msg_id)
        return
    
    try:
        bet = parse_bet(context.args[0], user_data['balance'])
        if bet <= 0 or user_data['balance'] < bet:
            await update.message.reply_text(f"鉂� 袨褕懈斜泻邪 褋褌邪胁泻懈! 袛芯褋褌褍锌薪芯: {format_number(user_data['balance'])}", reply_to_message_id=original_msg_id)
            return
    except:
        await update.message.reply_text("鉂� 袠褋锌芯谢褜蟹褍泄褌械: /斜邪褋泻械褌斜芯谢 100", reply_to_message_id=original_msg_id)
        return

    # 袨斜褉邪斜芯褌泻邪 锌褉褟屑芯谐芯 胁褘斜芯褉邪
    user_choice = None
    if len(context.args) >= 2:
        choice = context.args[1].lower()
        if choice in ['谐芯谢', 'goal', '谐', 'g']:
            user_choice = "goal"
        elif choice in ['屑懈屑芯', 'miss', '屑', 'm']:
            user_choice = "miss"

    # 袝褋谢懈 胁褘斜芯褉 褍泻邪蟹邪薪 鈥� 褋褉邪蟹褍 蟹邪锌褍褋泻邪械屑 懈谐褉褍
    if user_choice:
        await process_basketball_final(update, context, user, user_data, bet, user_choice, original_msg_id)
        return

    # 袝褋谢懈 胁褘斜芯褉 薪械 褍泻邪蟹邪薪 鈥� 锌芯泻邪蟹褘胁邪械屑 泻薪芯锌泻懈
    game_data_key = f'bb_{user.id}_{update.message.chat_id}_{original_msg_id}'
    context.user_data[game_data_key] = {
        'bet': bet,
        'original_msg_id': original_msg_id,
        'user_id': user.id
    }

    keyboard = [
        [InlineKeyboardButton("馃弨 谐芯谢 2.4", callback_data=f"bb_choice_goal_{game_data_key}"),
         InlineKeyboardButton("鉂� 屑懈屑芯 1.6", callback_data=f"bb_choice_miss_{game_data_key}")]
    ]
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    # 小懈薪懈泄 薪懈泻 懈谐褉芯泻邪 (褋褋褘谢泻邪 薪邪 锌褉芯褎懈谢褜)
    user_link = f'<a href="tg://user?id={user.id}">{user.full_name}</a>'
    
    await update.message.reply_text(
        f"{user_link}\n"
        f"馃弨 袘邪褋泻械褌斜芯谢 路 胁褘斜械褉懈 懈褋褏芯写!\n"
        f"路路路路路路路路路路路路路路路路路路路路路\n"
        f"馃捀 小褌邪胁泻邪: {format_number(bet)} Vscoin",
        parse_mode=ParseMode.HTML,
        reply_markup=reply_markup,
        reply_to_message_id=original_msg_id,
        disable_web_page_preview=True
    )

async def process_basketball_final(update, context, user, user_data, bet, user_choice, original_msg_id):
    """肖懈薪邪谢褜薪邪褟 芯斜褉邪斜芯褌泻邪 斜邪褋泻械褌斜芯谢邪 褋 袧袨袙袨袡 谢芯谐懈泻芯泄: 1,2,3 = 屑懈屑芯, 4,5 = 谐芯谢"""
    # 小锌懈褋褘胁邪械屑 褋褌邪胁泻褍
    user_data['balance'] -= bet
    db.update_user(user.id, user_data)

    # 袨褌锌褉邪胁谢褟械屑 邪薪懈屑邪褑懈褞
    animation_msg = await context.bot.send_dice(
        chat_id=update.effective_chat.id,
        emoji="馃弨",
        reply_to_message_id=original_msg_id
    )
    await asyncio.sleep(4)

    # 袧袨袙袗携 袥袨袚袠袣袗: 1,2,3 = 屑懈屑芯, 4,5 = 谐芯谢
    dice_value = animation_msg.dice.value
    is_actual_goal = (dice_value in [4, 5])  # 4 懈谢懈 5 = 袚袨袥
    actual_result_text = "谐芯谢" if is_actual_goal else "屑懈屑芯"
    
    choice_text = "谐芯谢" if user_choice == "goal" else "屑懈屑芯"
    
    # 袨锌褉械写械谢褟械屑 锌芯斜械写懈谢 谢懈 懈谐褉芯泻
    player_wins = (user_choice == "goal") == is_actual_goal

    # 小懈薪懈泄 薪懈泻 懈谐褉芯泻邪 (褋褋褘谢泻邪 薪邪 锌褉芯褎懈谢褜)
    user_link = f'<a href="tg://user?id={user.id}">{user.full_name}</a>'
    
    if player_wins:
        multiplier = 2.4 if user_choice == "goal" else 1.6
        win_amount = int(bet * multiplier)
        user_data['balance'] += win_amount
        user_data['games_played'] += 1
        user_data['wins'] += 1
        user_data['won_amount'] += win_amount

        result_message = (
            f"{user_link}\n"
            f"馃コ 袘邪褋泻械褌斜芯谢 路 袩芯斜械写邪! 鉁匼n"
            f"路路路路路路路路路路路路路路路路路路路路路\n"
            f"馃捀 小褌邪胁泻邪: {format_number(bet)} Vscoin\n"
            f"馃幉 袙褘斜褉邪薪芯: {choice_text}\n"
            f"馃挵 袙褘懈谐褉褘褕: 脳{multiplier} / {format_number(win_amount)} Vscoin\n"
            f"路路路路路路路路路路路路\n"
            f"鈿★笍 袠褌芯谐: <code>{actual_result_text}</code>"
        )
    else:
        user_data['games_played'] += 1
        user_data['losses'] += 1
        user_data['lost_amount'] += bet

        result_message = (
            f"{user_link}\n"
            f"馃槬 袘邪褋泻械褌斜芯谢 路 袩褉芯懈谐褉褘褕!\n"
            f"路路路路路路路路路路路路路路路路路路路路路\n"
            f"馃捀 小褌邪胁泻邪: {format_number(bet)} Vscoin\n"
            f"馃幉 袙褘斜褉邪薪芯: {choice_text}\n"
            f"路路路路路路路路路路路路\n"
            f"鈿★笍 袠褌芯谐: <code>{actual_result_text}</code>"
        )

    # 小芯褏褉邪薪褟械屑 褉械蟹褍谢褜褌邪褌
    db.update_user(user.id, user_data)
    await context.bot.send_message(
        chat_id=update.effective_chat.id,
        text=result_message,
        parse_mode=ParseMode.HTML,
        reply_to_message_id=original_msg_id,
        disable_web_page_preview=True
    )

async def basketball_callback(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """袨斜褉邪斜芯褌褔懈泻 泻薪芯锌芯泻 斜邪褋泻械褌斜芯谢邪"""
    query = update.callback_query
    await query.answer()

    user = query.from_user
    user_data = db.get_user(user.id)

    # 袩邪褉褋懈屑 写邪薪薪褘械
    data_parts = query.data.split('_')
    user_choice = data_parts[2]  # 'goal' 懈谢懈 'miss'
    game_data_key = '_'.join(data_parts[3:])

    # 袩褉芯胁械褉褟械屑 写邪薪薪褘械 懈谐褉褘
    if game_data_key not in context.user_data:
        await query.edit_message_text("鉂� 小械褋褋懈褟 懈谐褉褘 褍褋褌邪褉械谢邪. 袧邪褔薪懈褌械 蟹邪薪芯胁芯.")
        return

    game_data = context.user_data[game_data_key]

    # 袩褉芯胁械褉褟械屑, 褋芯胁锌邪写邪械褌 谢懈 锌芯谢褜蟹芯胁邪褌械谢褜
    if game_data.get('user_id') != user.id:
        await query.answer("鉂� 协褌邪 懈谐褉邪 薪邪褔邪褌邪 写褉褍谐懈屑 锌芯谢褜蟹芯胁邪褌械谢械屑.")
        return

    bet = game_data['bet']
    original_msg_id = game_data['original_msg_id']

    # 袩褉芯胁械褉褟械屑 斜邪谢邪薪褋
    if user_data['balance'] < bet:
        await query.edit_message_text("鉂� 袧械写芯褋褌邪褌芯褔薪芯 褋褉械写褋褌胁!")
        return

    # 袟邪锌褍褋泻邪械屑 懈谐褉褍
    await process_basketball_final(update, context, user, user_data, bet, user_choice, original_msg_id)
    
    # 校写邪谢褟械屑 褋芯芯斜褖械薪懈械 褋 泻薪芯锌泻邪屑懈
    await query.message.delete()
    
    # 校写邪谢褟械屑 写邪薪薪褘械 懈谐褉褘
    del context.user_data[game_data_key]


async def darts_game(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """袠谐褉邪 胁 写邪褉褌褋 褋 邪薪懈屑邪褑懈械泄 馃幆"""
    user = update.effective_user
    user_data = db.get_user(user.id)
    original_msg_id = update.message.message_id

    # 袩褉芯胁械褉泻懈
    if user_data.get('banned', False):
        await update.message.reply_text("鉂� 袙褘 蟹邪斜邪薪械薪褘!", reply_to_message_id=original_msg_id)
        return
    if len(context.args) < 1:
        await update.message.reply_text("袠褋锌芯谢褜蟹芯胁邪薪懈械: /写邪褉褌褋 [褋褌邪胁泻邪] (泻褉邪褋薪芯械/斜械谢芯械/褑械薪褌褉/屑懈屑芯)", reply_to_message_id=original_msg_id)
        return
    
    try:
        bet = parse_bet(context.args[0], user_data['balance'])
        if bet <= 0 or user_data['balance'] < bet:
            await update.message.reply_text(f"鉂� 袨褕懈斜泻邪 褋褌邪胁泻懈! 袛芯褋褌褍锌薪芯: {format_number(user_data['balance'])}", reply_to_message_id=original_msg_id)
            return
    except:
        await update.message.reply_text("鉂� 袠褋锌芯谢褜蟹褍泄褌械: /写邪褉褌褋 100", reply_to_message_id=original_msg_id)
        return

    # 袨斜褉邪斜芯褌泻邪 锌褉褟屑芯谐芯 胁褘斜芯褉邪
    user_choice = None
    if len(context.args) >= 2:
        choice = ' '.join(context.args[1:]).lower()
        
        if choice in ['泻褉邪褋薪芯械', '泻褉邪褋薪褘泄', '泻褉邪褋薪', 'red']:
            user_choice = "red"
        elif choice in ['斜械谢芯械', '斜械谢褘泄', '斜械谢', 'white']:
            user_choice = "white"
        elif choice in ['褑械薪褌褉', '褑械薪褌褉芯胁芯械', 'center', 'mid']:
            user_choice = "center"
        elif choice in ['屑懈屑芯', 'miss', '锌褉芯屑邪褏']:
            user_choice = "miss"

    # 袝褋谢懈 胁褘斜芯褉 褍泻邪蟹邪薪 鈥� 褋褉邪蟹褍 蟹邪锌褍褋泻邪械屑 懈谐褉褍
    if user_choice:
        await process_darts_final(update, context, user, user_data, bet, user_choice, original_msg_id)
        return

    # 袝褋谢懈 胁褘斜芯褉 薪械 褍泻邪蟹邪薪 鈥� 锌芯泻邪蟹褘胁邪械屑 泻薪芯锌泻懈
    game_data_key = f'dart_{user.id}_{update.message.chat_id}_{original_msg_id}'
    context.user_data[game_data_key] = {
        'bet': bet,
        'original_msg_id': original_msg_id,
        'user_id': user.id
    }

    keyboard = [
        [InlineKeyboardButton("馃敶 袣褉邪褋薪芯械 (褏1.9)", callback_data=f"dart_choice_red_{game_data_key}")],
        [InlineKeyboardButton("鈿笍 袘械谢芯械 (褏2.5)", callback_data=f"dart_choice_white_{game_data_key}")],
        [InlineKeyboardButton("馃幆 笑械薪褌褉 (褏5.5)", callback_data=f"dart_choice_center_{game_data_key}")],
        [InlineKeyboardButton("馃槸 袦懈屑芯 (褏5.5)", callback_data=f"dart_choice_miss_{game_data_key}")]
    ]
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    # 小懈薪懈泄 薪懈泻 懈谐褉芯泻邪 (褋褋褘谢泻邪 薪邪 锌褉芯褎懈谢褜)
    user_link = f'<a href="tg://user?id={user.id}">{user.full_name}</a>'
    
    await update.message.reply_text(
        f"{user_link}\n"
        f"馃幆 袛邪褉褌褋 路 胁褘斜械褉懈 懈褋褏芯写!\n"
        f"路路路路路路路路路路路路路路路路路路路路路\n"
        f"馃捀 小褌邪胁泻邪: {format_number(bet)} Vscoin\n\n"
        f"<code>馃敯 袣芯褝褎褎懈褑懈械薪褌褘:</code>\n"
        f"<code>馃敶 袣褉邪褋薪芯械 (褏1.9)</code>\n"
        f"<code>鈿笍 袘械谢芯械 (褏2.5)</code>\n"
        f"<code>馃幆 笑械薪褌褉 (褏5.5)</code>\n"
        f"<code>馃槸 袦懈屑芯 (褏5.5)</code>",
        parse_mode=ParseMode.HTML,
        reply_markup=reply_markup,
        reply_to_message_id=original_msg_id,
        disable_web_page_preview=True
    )

async def process_darts_final(update, context, user, user_data, bet, user_choice, original_msg_id):
    """肖懈薪邪谢褜薪邪褟 芯斜褉邪斜芯褌泻邪 写邪褉褌褋邪"""
    # 小锌懈褋褘胁邪械屑 褋褌邪胁泻褍
    user_data['balance'] -= bet
    db.update_user(user.id, user_data)

    # 袨褌锌褉邪胁谢褟械屑 邪薪懈屑邪褑懈褞 写邪褉褌褋邪
    animation_msg = await context.bot.send_dice(
        chat_id=update.effective_chat.id,
        emoji="馃幆",
        reply_to_message_id=original_msg_id
    )
    await asyncio.sleep(4)  # 袞写褢屑 蟹邪胁械褉褕械薪懈褟 邪薪懈屑邪褑懈懈 写邪褉褌褋邪

    # 袨锌褉械写械谢褟械屑 褉械蟹褍谢褜褌邪褌 懈蟹 邪薪懈屑邪褑懈懈
    dice_value = animation_msg.dice.value
    
    # 袥芯谐懈泻邪 写邪褉褌褋邪 胁 Telegram:
    # 1-5 = 屑懈屑芯 (胁薪械 屑懈褕械薪懈)
    # 6 = 锌芯锌邪写邪薪懈械 胁 褑械薪褌褉
    # 袧芯 屑褘 屑芯卸械屑 褋芯蟹写邪褌褜 褋胁芯褞 谢芯谐懈泻褍:
    # 1-2 = 泻褉邪褋薪芯械, 3-4 = 斜械谢芯械, 5 = 褑械薪褌褉, 6 = 屑懈屑芯 (懈谢懈 薪邪芯斜芯褉芯褌)
    
    # 袦袨携 袥袨袚袠袣袗 写谢褟 褉邪蟹薪芯芯斜褉邪蟹懈褟:
    # 1-2 = 馃敶 袣褉邪褋薪芯械
    # 3-4 = 鈿笍 袘械谢芯械  
    # 5 = 馃幆 笑械薪褌褉
    # 6 = 馃槸 袦懈屑芯 (胁薪械 屑懈褕械薪懈)
    
    if dice_value in [1, 2]:
        actual_result = "red"
        actual_result_text = "泻褉邪褋薪芯械 馃敶"
    elif dice_value in [3, 4]:
        actual_result = "white"
        actual_result_text = "斜械谢芯械 鈿笍"
    elif dice_value == 5:
        actual_result = "center"
        actual_result_text = "褑械薪褌褉 馃幆"
    else:  # dice_value == 6
        actual_result = "miss"
        actual_result_text = "屑懈屑芯 馃槸"
    
    # 袨锌褉械写械谢褟械屑 胁褘懈谐褉褘褕
    choice_text_map = {
        "red": "泻褉邪褋薪芯械",
        "white": "斜械谢芯械", 
        "center": "褑械薪褌褉",
        "miss": "屑懈屑芯"
    }
    
    choice_text = choice_text_map.get(user_choice, "薪械懈蟹胁械褋褌薪芯")
    
    # 袦薪芯卸懈褌械谢懈
    multipliers = {
        "red": 1.9,
        "white": 2.5,
        "center": 5.5,
        "miss": 5.5
    }
    
    # 袨锌褉械写械谢褟械屑 锌芯斜械写懈谢 谢懈 懈谐褉芯泻
    player_wins = (user_choice == actual_result)

    # 小懈薪懈泄 薪懈泻 懈谐褉芯泻邪 (褋褋褘谢泻邪 薪邪 锌褉芯褎懈谢褜)
    user_link = f'<a href="tg://user?id={user.id}">{user.full_name}</a>'
    
    if player_wins:
        multiplier = multipliers[user_choice]
        win_amount = int(bet * multiplier)
        user_data['balance'] += win_amount
        user_data['games_played'] += 1
        user_data['wins'] += 1
        user_data['won_amount'] += win_amount

        result_message = (
            f"{user_link}\n"
            f"馃帄 袛邪褉褌褋 路 袩芯斜械写邪! 鉁匼n"
            f"路路路路路路路路路路路路路路路路路路路路路\n"
            f"馃捀 小褌邪胁泻邪: {format_number(bet)} Vscoin\n"
            f"馃幉 袙褘斜褉邪薪芯: {choice_text}\n"
            f"馃挵 袙褘懈谐褉褘褕: 褏{multiplier} / {format_number(win_amount)} Vscoin\n"
            f"路路路路路路路路路路路路\n"
            f"鈿★笍 袙褘锌邪谢芯: {actual_result_text}"
        )
    else:
        user_data['games_played'] += 1
        user_data['losses'] += 1
        user_data['lost_amount'] += bet

        result_message = (
            f"{user_link}\n"
            f"馃槪 袛邪褉褌褋 路 袩褉芯懈谐褉褘褕!\n"
            f"路路路路路路路路路路路路路路路路路路路路路\n"
            f"馃捀 小褌邪胁泻邪: {format_number(bet)} Vscoin\n"
            f"馃幉 袙褘斜褉邪薪芯: {choice_text}\n"
            f"路路路路路路路路路路路路\n"
            f"鈿★笍 袙褘锌邪谢芯: {actual_result_text}"
        )

    # 小芯褏褉邪薪褟械屑 褉械蟹褍谢褜褌邪褌
    db.update_user(user.id, user_data)
    await context.bot.send_message(
        chat_id=update.effective_chat.id,
        text=result_message,
        parse_mode=ParseMode.HTML,
        reply_to_message_id=original_msg_id,
        disable_web_page_preview=True
    )

async def darts_callback(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """袨斜褉邪斜芯褌褔懈泻 泻薪芯锌芯泻 写邪褉褌褋邪"""
    query = update.callback_query
    await query.answer()

    user = query.from_user
    user_data = db.get_user(user.id)

    # 袩邪褉褋懈屑 写邪薪薪褘械
    data_parts = query.data.split('_')
    user_choice = data_parts[2]  # 'red', 'white', 'center', 'miss'
    game_data_key = '_'.join(data_parts[3:])

    # 袩褉芯胁械褉褟械屑 写邪薪薪褘械 懈谐褉褘
    if game_data_key not in context.user_data:
        await query.edit_message_text("鉂� 小械褋褋懈褟 懈谐褉褘 褍褋褌邪褉械谢邪. 袧邪褔薪懈褌械 蟹邪薪芯胁芯.")
        return

    game_data = context.user_data[game_data_key]

    # 袩褉芯胁械褉褟械屑, 褋芯胁锌邪写邪械褌 谢懈 锌芯谢褜蟹芯胁邪褌械谢褜
    if game_data.get('user_id') != user.id:
        await query.answer("鉂� 协褌邪 懈谐褉邪 薪邪褔邪褌邪 写褉褍谐懈屑 锌芯谢褜蟹芯胁邪褌械谢械屑.")
        return

    bet = game_data['bet']
    original_msg_id = game_data['original_msg_id']

    # 袩褉芯胁械褉褟械屑 斜邪谢邪薪褋
    if user_data['balance'] < bet:
        await query.edit_message_text("鉂� 袧械写芯褋褌邪褌芯褔薪芯 褋褉械写褋褌胁!")
        return

    # 袟邪锌褍褋泻邪械屑 懈谐褉褍
    await process_darts_final(update, context, user, user_data, bet, user_choice, original_msg_id)
    
    # 校写邪谢褟械屑 褋芯芯斜褖械薪懈械 褋 泻薪芯锌泻邪屑懈
    await query.message.delete()
    
    # 校写邪谢褟械屑 写邪薪薪褘械 懈谐褉褘
    del context.user_data[game_data_key]

async def process_darts_final(update, context, user, user_data, bet, user_choice, original_msg_id):
    """肖懈薪邪谢褜薪邪褟 芯斜褉邪斜芯褌泻邪 写邪褉褌褋邪 褋 袠小袩袪袗袙袥袝袧袧袨袡 谢芯谐懈泻芯泄"""
    # 小锌懈褋褘胁邪械屑 褋褌邪胁泻褍
    user_data['balance'] -= bet
    db.update_user(user.id, user_data)

    # 袨褌锌褉邪胁谢褟械屑 邪薪懈屑邪褑懈褞 写邪褉褌褋邪
    animation_msg = await context.bot.send_dice(
        chat_id=update.effective_chat.id,
        emoji="馃幆",
        reply_to_message_id=original_msg_id
    )
    await asyncio.sleep(4)

    # 袠小袩袪袗袙袥袝袧袧袗携 袥袨袚袠袣袗:
    # 6 = 屑懈屑芯
    # 5 = 褑械薪褌褉
    # 3-4 = 斜械谢芯械
    # 1-2 = 泻褉邪褋薪芯械
    dice_value = animation_msg.dice.value
    
    if dice_value == 1:
        actual_result = "miss"
        actual_result_text = "屑懈屑芯 馃槸"
    elif dice_value == 6:
        actual_result = "center"
        actual_result_text = "褑械薪褌褉 馃幆"
    elif dice_value in [3,5 ]:
        actual_result = "white"
        actual_result_text = "斜械谢芯械 鈿笍"
    else: # dice_value in [1, 5]
        actual_result = "red"
        actual_result_text = "泻褉邪褋薪芯械 馃敶"
    
    # 袨锌褉械写械谢褟械屑 胁褘懈谐褉褘褕
    choice_text_map = {
        "red": "泻褉邪褋薪芯械",
        "white": "斜械谢芯械", 
        "center": "褑械薪褌褉",
        "miss": "屑懈屑芯"
    }
    
    choice_text = choice_text_map.get(user_choice, "薪械懈蟹胁械褋褌薪芯")
    
    # 袦薪芯卸懈褌械谢懈
    multipliers = {
        "red": 1.9,
        "white": 2.5,
        "center": 5.5,
        "miss": 5.5
    }
    
    # 袨锌褉械写械谢褟械屑 锌芯斜械写懈谢 谢懈 懈谐褉芯泻
    player_wins = (user_choice == actual_result)

    # 小懈薪懈泄 薪懈泻 懈谐褉芯泻邪 (褋褋褘谢泻邪 薪邪 锌褉芯褎懈谢褜)
    user_link = f'<a href="tg://user?id={user.id}">{user.full_name}</a>'
    
    if player_wins:
        multiplier = multipliers[user_choice]
        win_amount = int(bet * multiplier)
        user_data['balance'] += win_amount
        user_data['games_played'] += 1
        user_data['wins'] += 1
        user_data['won_amount'] += win_amount

        result_message = (
            f"{user_link}\n"
            f"馃帄 袛邪褉褌褋 路 袩芯斜械写邪! 鉁匼n"
            f"路路路路路路路路路路路路路路路路路路路路路\n"
            f"馃捀 小褌邪胁泻邪: {format_number(bet)} Vscoin\n"
            f"馃幉 袙褘斜褉邪薪芯: {choice_text}\n"
            f"馃挵 袙褘懈谐褉褘褕: 褏{multiplier} / {format_number(win_amount)} Vscoin\n"
            f"路路路路路路路路路路路路\n"
            f"鈿★笍 袙褘锌邪谢芯: {actual_result_text}"
        )
    else:
        user_data['games_played'] += 1
        user_data['losses'] += 1
        user_data['lost_amount'] += bet

        result_message = (
            f"{user_link}\n"
            f"馃槪 袛邪褉褌褋 路 袩褉芯懈谐褉褘褕!\n"
            f"路路路路路路路路路路路路路路路路路路路路路\n"
            f"馃捀 小褌邪胁泻邪: {format_number(bet)} Vscoin\n"
            f"馃幉 袙褘斜褉邪薪芯: {choice_text}\n"
            f"路路路路路路路路路路路路\n"
            f"鈿★笍 袙褘锌邪谢芯: {actual_result_text}"
        )

    # 小芯褏褉邪薪褟械屑 褉械蟹褍谢褜褌邪褌
    db.update_user(user.id, user_data)
    await context.bot.send_message(
        chat_id=update.effective_chat.id,
        text=result_message,
        parse_mode=ParseMode.HTML,
        reply_to_message_id=original_msg_id,
        disable_web_page_preview=True
    )

async def roulette_game(update: Update, context: ContextTypes.DEFAULT_TYPE):
    user = update.effective_user
    user_data = db.get_user(user.id)
    
    if user_data.get('banned', False):
        await update.message.reply_text("袙褘 蟹邪斜邪薪械薪褘 懈 薪械 屑芯卸械褌械 懈谐褉邪褌褜")
        return
    
    if len(context.args) < 2:
        await update.message.reply_text("袠褋锌芯谢褜蟹芯胁邪薪懈械: '褉褍谢械褌泻邪 [褋褌邪胁泻邪] [褑胁械褌/褔懈褋谢芯]'\n笑胁械褌: 泻 (泻褉邪褋薪褘泄) 懈谢懈 褔 (褔械褉薪褘泄)\n效懈褋谢芯: 芯褌 0 写芯 36")
        return
    
    try:
        bet = parse_bet(context.args[0], user_data['balance'])
        choice = context.args[1].lower()
    except:
        await update.message.reply_text("袧械胁械褉薪褘泄 褎芯褉屑邪褌 褋褌邪胁泻懈 懈谢懈 胁褘斜芯褉邪")
        return
    
    if bet <= 0:
        await update.message.reply_text("小褌邪胁泻邪 写芯谢卸薪邪 斜褘褌褜 锌芯谢芯卸懈褌械谢褜薪芯泄")
        return
    
    if user_data['balance'] < bet:
        await update.message.reply_text("袧械写芯褋褌邪褌芯褔薪芯 褋褉械写褋褌胁")
        return
    
    user_data['balance'] -= bet
    db.update_user(user.id, user_data)
    
    if choice in ['泻', '泻褉邪褋薪褘泄']:
        bet_type = 'red'
        multiplier = 2
    elif choice in ['褔', '褔械褉薪褘泄']:
        bet_type = 'black'
        multiplier = 2
    elif choice.isdigit() and 0 <= int(choice) <= 36:
        bet_type = 'number'
        choice_number = int(choice)
        multiplier = 36
    else:
        user_data['balance'] += bet
        db.update_user(user.id, user_data)
        await update.message.reply_text("袧械胁械褉薪褘泄 褌懈锌 褋褌邪胁泻懈. 袠褋锌芯谢褜蟹褍泄褌械: 泻 (泻褉邪褋薪褘泄), 褔 (褔械褉薪褘泄) 懈谢懈 褔懈褋谢芯 芯褌 0 写芯 36")
        return
    
    result_number = random.randint(0, 36)
    
    red_numbers = [1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36]
    if result_number == 0:
        result_color = 'green'
    elif result_number in red_numbers:
        result_color = 'red'
    else:
        result_color = 'black'
    
    if bet_type == 'number':
        is_win = (choice_number == result_number)
    else:
        is_win = (bet_type == result_color)
    
    message = await update.message.reply_text("馃幇 袣褉褍褌懈屑 褉褍谢械褌泻褍...")
    
    for _ in range(5):
        random_num = random.randint(0, 36)
        random_color = 'green' if random_num == 0 else 'red' if random_num in red_numbers else 'black'
        color_emoji = '馃煝' if random_color == 'green' else '馃敶' if random_color == 'red' else '鈿笍'
        await message.edit_text(f"馃幇 袪褍谢械褌泻邪 泻褉褍褌懈褌褋褟...\n\n袙褘锌邪谢芯: {random_num} {color_emoji}")
        await asyncio.sleep(0.5)
    
    result_color_emoji = '馃煝' if result_color == 'green' else '馃敶' if result_color == 'red' else '鈿笍'
    
    if is_win:
        win_amount = int(bet * multiplier)
        user_data['balance'] += win_amount
        user_data['games_played'] += 1
        user_data['wins'] += 1
        user_data['won_amount'] += win_amount
        
        result_text = (
            f"馃幇 袪褍谢械褌泻邪\n\n"
            f"小褌邪胁泻邪: {format_number(bet)} Vscoin\n"
            f"袙邪褕 胁褘斜芯褉: {choice}\n"
            f"袙褘锌邪谢芯: {result_number} {result_color_emoji}\n\n"
            f"袠褌芯谐: 锌芯斜械写邪! 馃帀\n\n"
            f"馃挵 袙褘懈谐褉褘褕: {format_number(win_amount)} Vscoin\n"
            f"馃挵 袧芯胁褘泄 斜邪谢邪薪褋: {format_number(user_data['balance'])} Vscoin"
        )
    else:
        user_data['games_played'] += 1
        user_data['losses'] += 1
        user_data['lost_amount'] += bet
        
        result_text = (
            f"馃幇 袪褍谢械褌泻邪\n\n"
            f"小褌邪胁泻邪: {format_number(bet)} Vscoin\n"
            f"袙邪褕 胁褘斜芯褉: {choice}\n"
            f"袙褘锌邪谢芯: {result_number} {result_color_emoji}\n\n"
            f"袠褌芯谐: 锌褉芯懈谐褉褘褕 馃槙\n\n"
            f"馃捀 袩褉芯懈谐褉褘褕: {format_number(bet)} Vscoin\n"
            f"馃挵 袧芯胁褘泄 斜邪谢邪薪褋: {format_number(user_data['balance'])} Vscoin"
        )
    
    db.update_user(user.id, user_data)
    await message.edit_text(result_text)

# ============ 袠袚袪袗 21 (袛袙袗袛笑袗孝鞋 袨袛袧袨) ============

async def twentyone_game(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """袟邪锌褍褋泻 懈谐褉褘 21 (写胁邪写褑邪褌褜 芯写薪芯)"""
    user = update.effective_user
    user_data = db.get_user(user.id)
    original_msg_id = update.message.message_id

    # 袩褉芯胁械褉泻懈
    if user_data.get('banned', False):
        await update.message.reply_text("鉂� 袙褘 蟹邪斜邪薪械薪褘!", reply_to_message_id=original_msg_id)
        return
    
    if len(context.args) < 1:
        help_text = (
            "馃崁 <b>21 (袛胁邪写褑邪褌褜 芯写薪芯)</b>\n"
            "小褌邪胁泻邪: /21 [褋褍屑屑邪]\n"
            "袧邪斜械褉懈褌械 泻邪褉褌 斜谢懈卸械 泻 21, 褔械屑 褍 写懈谢械褉邪!"
        )
        await update.message.reply_text(help_text, parse_mode=ParseMode.HTML, reply_to_message_id=original_msg_id)
        return

    try:
        bet = parse_bet(context.args[0], user_data['balance'])
        if bet <= 0 or user_data['balance'] < bet:
            await update.message.reply_text(f"鉂� 袨褕懈斜泻邪! 袛芯褋褌褍锌薪芯: {format_number(user_data['balance'])}", reply_to_message_id=original_msg_id)
            return
    except:
        await update.message.reply_text("鉂� 袠褋锌芯谢褜蟹褍泄: /21 100", reply_to_message_id=original_msg_id)
        return

    # 小芯蟹写邪褢屑 泻谢褞褔 写谢褟 懈谐褉褘 褋 user_id
    game_key = f'twentyone_{user.id}_{int(time.time())}_{random.randint(1000, 9999)}'
    
    # 小芯蟹写邪褢屑 泻芯谢芯写褍
    suits = ['鈾狅笍', '鈾ワ笍', '鈾︼笍', '鈾ｏ笍']
    ranks = ['2', '3', '4', '5', '6', '7', '8', '9', '10', 'J', 'Q', 'K', 'A']
    deck = [f"{rank}{suit}" for suit in suits for rank in ranks]
    random.shuffle(deck)
    
    # 袪邪蟹写邪褢屑 薪邪褔邪谢褜薪褘械 泻邪褉褌褘
    player_cards = [deck.pop(), deck.pop()]
    dealer_cards = [deck.pop(), deck.pop()]
    
    # 小芯褏褉邪薪褟械屑 懈谐褉褍
    context.user_data[game_key] = {
        'bet': bet,
        'deck': deck,
        'player_cards': player_cards,
        'dealer_cards': dealer_cards,
        'player_score': calculate_score(player_cards),
        'dealer_score': calculate_score(dealer_cards),
        'game_state': 'player_turn',
        'original_msg_id': original_msg_id,
        'user_id': user.id,
        'game_active': True,
        'created_at': time.time()
    }

    # 小锌懈褋褘胁邪械屑 褋褌邪胁泻褍
    user_data['balance'] -= bet
    db.update_user(user.id, user_data)

    # 袩芯泻邪蟹褘胁邪械屑 薪邪褔邪谢褜薪褘泄 褝泻褉邪薪
    keyboard = [
        [InlineKeyboardButton("馃幃 袧邪褔邪褌褜 懈谐褉褍", callback_data=f"twentyone_start_{user.id}_{game_key}")],
        [InlineKeyboardButton("鉂� 袨褌屑械薪懈褌褜", callback_data=f"twentyone_cancel_{user.id}_{game_key}")]
    ]
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    user_link = f'<a href="tg://user?id={user.id}">{user.full_name}</a>'
    
    await update.message.reply_text(
        f"{user_link}\n"
        f"馃崁 21 路 薪邪褔薪懈 懈谐褉褍!\n"
        f"路路路路路路路路路路路路路路路路路路路路路\n"
        f"馃捀 小褌邪胁泻邪: {format_number(bet)} VsCoin",
        parse_mode=ParseMode.HTML,
        reply_markup=reply_markup,
        reply_to_message_id=original_msg_id,
        disable_web_page_preview=True
    )

def calculate_score(cards):
    """袪邪褋褋褔懈褌邪褌褜 褋褍屑屑褍 芯褔泻芯胁 胁 泻邪褉褌邪褏"""
    score = 0
    aces = 0
    
    for card in cards:
        # 袠蟹胁谢械泻邪械屑 褉邪薪谐 泻邪褉褌褘 (褍斜懈褉邪械屑 褝屑芯写蟹懈 屑邪褋褌懈)
        rank = card[:-2] if len(card) > 2 else card[:-1]
        
        if rank in ['J', 'Q', 'K']:
            score += 10
        elif rank == 'A':
            aces += 1
            score += 11
        else:
            score += int(rank)
    
    # 袣芯褉褉械泻褌懈褉褍械屑 褌褍蟹褘 械褋谢懈 褋褍屑屑邪 > 21
    while score > 21 and aces > 0:
        score -= 10  # 袠蟹屑械薪褟械屑 褌褍蟹 褋 11 薪邪 1
        aces -= 1
    
    return score

async def twentyone_callback(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """袨斜褉邪斜芯褌褔懈泻 胁褋械褏 callback 懈谐褉褘 21"""
    query = update.callback_query
    
    # 小薪邪褔邪谢邪 锌褉芯胁械褉褟械屑 邪胁褌芯褉懈蟹邪褑懈褞
    data = query.data
    parts = data.split('_')
    
    if len(parts) < 4:
        await query.answer("鉂� 袨褕懈斜泻邪 胁 写邪薪薪褘褏 懈谐褉褘", show_alert=True)
        return
    
    action = parts[1]
    callback_user_id = int(parts[2])
    game_key = '_'.join(parts[3:])
    
    user = query.from_user
    
    # 袩褉芯胁械褉褟械屑, 褔褌芯 薪邪卸邪胁褕懈泄 泻薪芯锌泻褍 - 褌芯褌 卸械 锌芯谢褜蟹芯胁邪褌械谢褜
    if user.id != callback_user_id:
        await query.answer("鉂� 协褌芯 薪械 胁邪褕邪 懈谐褉邪!", show_alert=True)
        return
    
    await query.answer()
    
    user_data = db.get_user(user.id)
    
    # 袩芯谢褍褔邪械屑 写邪薪薪褘械 懈谐褉褘
    game_data = context.user_data.get(game_key)
    if not game_data:
        await query.edit_message_text("鉂� 袠谐褉邪 薪械 薪邪泄写械薪邪 懈谢懈 蟹邪胁械褉褕械薪邪")
        return
    
    # 袩褉芯胁械褉褟械屑 褌邪泄屑邪褍褌 懈谐褉褘 (30 屑懈薪褍褌)
    if time.time() - game_data.get('created_at', 0) > 1800:
        # 袙芯蟹胁褉邪褖邪械屑 褋褌邪胁泻褍 锌褉懈 褌邪泄屑邪褍褌械
        user_data['balance'] += game_data['bet']
        db.update_user(user.id, user_data)
        del context.user_data[game_key]
        await query.edit_message_text("鉂� 袠谐褉邪 褍褋褌邪褉械谢邪. 小褌邪胁泻邪 胁芯蟹胁褉邪褖械薪邪.")
        return
    
    if game_data['user_id'] != user.id:
        await query.answer("鉂� 协褌芯 薪械 胁邪褕邪 懈谐褉邪", show_alert=True)
        return
    
    if action == "start":
        await twentyone_play_round(query, context, game_data, game_key, user, user_data)
    
    elif action == "cancel":
        # 袙芯蟹胁褉邪褖邪械屑 褋褌邪胁泻褍
        user_data['balance'] += game_data['bet']
        db.update_user(user.id, user_data)
        del context.user_data[game_key]
        await query.edit_message_text("鉂� 袠谐褉邪 芯褌屑械薪械薪邪. 小褌邪胁泻邪 胁芯蟹胁褉邪褖械薪邪.")
    
    elif action == "hit":
        await twentyone_hit(query, context, game_data, game_key, user, user_data)
    
    elif action == "stand":
        await twentyone_stand(query, context, game_data, game_key, user, user_data)
    
    elif action == "double":
        await twentyone_double(query, context, game_data, game_key, user, user_data)

async def twentyone_play_round(query, context, game_data, game_key, user, user_data):
    """袩芯泻邪蟹邪褌褜 褌械泻褍褖懈泄 褉邪褍薪写 懈谐褉褘 21"""
    # 肖芯褉屑邪褌懈褉褍械屑 泻邪褉褌褘 写谢褟 芯褌芯斜褉邪卸械薪懈褟
    player_cards_display = ' 鈥� '.join(game_data['player_cards'])
    dealer_cards_display = game_data['dealer_cards'][0] + ' 鈥� 鉂�'
    
    player_score = game_data['player_score']
    
    # 小芯蟹写邪械屑 泻谢邪胁懈邪褌褍褉褍 褋 泻薪芯锌泻邪屑懈 写械泄褋褌胁懈泄
    keyboard = []
    
    # 袣薪芯锌泻懈 写谢褟 懈谐褉芯泻邪 (械褋谢懈 薪械 锌械褉械斜芯褉)
    if player_score <= 21:
        keyboard.append([
            InlineKeyboardButton("鉃� 袝褖褢", callback_data=f"twentyone_hit_{user.id}_{game_key}"),
            InlineKeyboardButton("鉀� 啸胁邪褌懈褌", callback_data=f"twentyone_stand_{user.id}_{game_key}")
        ])
        
        # 袣薪芯锌泻邪 褍写胁芯械薪懈褟 (褌芯谢褜泻芯 械褋谢懈 2 泻邪褉褌褘 懈 斜邪谢邪薪褋 锌芯蟹胁芯谢褟械褌)
        if len(game_data['player_cards']) == 2 and user_data['balance'] >= game_data['bet']:
            keyboard.append([InlineKeyboardButton("馃挵 校写胁芯懈褌褜 (x2)", callback_data=f"twentyone_double_{user.id}_{game_key}")])
    
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    user_link = f'<a href="tg://user?id={user.id}">{user.full_name}</a>'
    
    await query.edit_message_text(
        f"{user_link}\n"
        f"馃崁 21 路 懈谐褉邪 懈写褢褌\n"
        f"路路路路路路路路路路路路路路路路路路路路路\n"
        f"馃捀 小褌邪胁泻邪: {format_number(game_data['bet'])} VsCoin\n\n"
        f"馃さ鈥嶁檪 袛懈谢械褉:\n"
        f"{dealer_cards_display}\n"
        f"路路路路路路路路路路路路\n"
        f"馃 孝褘:\n"
        f"{player_cards_display} | {player_score}\n\n"
        f"袙褘斜械褉懈 写械泄褋褌胁懈械:",
        parse_mode=ParseMode.HTML,
        reply_markup=reply_markup
    )

async def twentyone_hit(query, context, game_data, game_key, user, user_data):
    """袠谐褉芯泻 斜械褉械褌 械褖械 泻邪褉褌褍"""
    # 袛芯斜邪胁谢褟械屑 泻邪褉褌褍 懈谐褉芯泻褍
    game_data['player_cards'].append(game_data['deck'].pop())
    game_data['player_score'] = calculate_score(game_data['player_cards'])
    
    # 袩褉芯胁械褉褟械屑 锌械褉械斜芯褉
    if game_data['player_score'] > 21:
        await twentyone_bust(query, context, game_data, game_key, user, user_data)
    else:
        context.user_data[game_key] = game_data
        await twentyone_play_round(query, context, game_data, game_key, user, user_data)

async def twentyone_stand(query, context, game_data, game_key, user, user_data):
    """袠谐褉芯泻 芯褋褌邪薪邪胁谢懈胁邪械褌褋褟, 褏芯写 写懈谢械褉邪"""
    # 袛懈谢械褉 斜械褉械褌 泻邪褉褌褘 锌芯 锌褉邪胁懈谢邪屑 (写芯 17)
    while game_data['dealer_score'] < 17:
        game_data['dealer_cards'].append(game_data['deck'].pop())
        game_data['dealer_score'] = calculate_score(game_data['dealer_cards'])
    
    await twentyone_show_result(query, context, game_data, game_key, user, user_data)

async def twentyone_double(query, context, game_data, game_key, user, user_data):
    """校写胁芯械薪懈械 褋褌邪胁泻懈"""
    # 袩褉芯胁械褉褟械屑 斜邪谢邪薪褋
    if user_data['balance'] < game_data['bet']:
        await query.answer("鉂� 袧械写芯褋褌邪褌芯褔薪芯 褋褉械写褋褌胁 写谢褟 褍写胁芯械薪懈褟", show_alert=True)
        return
    
    # 校写胁邪懈胁邪械屑 褋褌邪胁泻褍
    user_data['balance'] -= game_data['bet']
    game_data['bet'] *= 2
    
    # 袠谐褉芯泻 斜械褉械褌 芯写薪褍 泻邪褉褌褍
    game_data['player_cards'].append(game_data['deck'].pop())
    game_data['player_score'] = calculate_score(game_data['player_cards'])
    
    # 小芯褏褉邪薪褟械屑 懈蟹屑械薪械薪懈褟
    db.update_user(user.id, user_data)
    
    # 袩褉芯胁械褉褟械屑 锌械褉械斜芯褉
    if game_data['player_score'] > 21:
        await twentyone_bust(query, context, game_data, game_key, user, user_data)
    else:
        # 袛懈谢械褉 斜械褉械褌 泻邪褉褌褘
        while game_data['dealer_score'] < 17:
            game_data['dealer_cards'].append(game_data['deck'].pop())
            game_data['dealer_score'] = calculate_score(game_data['dealer_cards'])
        
        await twentyone_show_result(query, context, game_data, game_key, user, user_data)

async def twentyone_bust(query, context, game_data, game_key, user, user_data):
    """袠谐褉芯泻 锌褉芯懈谐褉邪谢 (锌械褉械斜芯褉)"""
    user_data['games_played'] += 1
    user_data['losses'] += 1
    user_data['lost_amount'] += game_data['bet']
    
    # 肖芯褉屑邪褌懈褉褍械屑 泻邪褉褌褘 写谢褟 芯褌芯斜褉邪卸械薪懈褟
    player_cards_display = ' 鈥� '.join(game_data['player_cards'])
    dealer_cards_display = ' 鈥� '.join(game_data['dealer_cards'])
    
    user_link = f'<a href="tg://user?id={user.id}">{user.full_name}</a>'
    
    await query.edit_message_text(
        f"{user_link}\n"
        f"馃槬 21 路 袩褉芯懈谐褉褘褕!\n"
        f"路路路路路路路路路路路路路路路路路路路路路\n"
        f"馃捀 小褌邪胁泻邪: {format_number(game_data['bet'])} VsCoin\n\n"
        f"馃さ鈥嶁檪 袛懈谢械褉:\n"
        f"{dealer_cards_display} | {game_data['dealer_score']}\n"
        f"路路路路路路路路路路路路\n"
        f"馃 孝褘:\n"
        f"{player_cards_display} | {game_data['player_score']}\n\n"
        f"馃様 袧械 锌芯胁械蟹谢芯! 校 写懈谢械褉邪 斜芯谢褜褕械.",
        parse_mode=ParseMode.HTML
    )
    
    # 小芯褏褉邪薪褟械屑 懈蟹屑械薪械薪懈褟 懈 芯褔懈褖邪械屑 懈谐褉褍
    db.update_user(user.id, user_data)
    del context.user_data[game_key]

async def twentyone_show_result(query, context, game_data, game_key, user, user_data):
    """袩芯泻邪蟹邪褌褜 褉械蟹褍谢褜褌邪褌 懈谐褉褘"""
    player_score = game_data['player_score']
    dealer_score = game_data['dealer_score']
    
    # 肖芯褉屑邪褌懈褉褍械屑 泻邪褉褌褘 写谢褟 芯褌芯斜褉邪卸械薪懈褟
    player_cards_display = ' 鈥� '.join(game_data['player_cards'])
    dealer_cards_display = ' 鈥� '.join(game_data['dealer_cards'])
    
    user_link = f'<a href="tg://user?id={user.id}">{user.full_name}</a>'
    
    # 袨锌褉械写械谢褟械屑 褉械蟹褍谢褜褌邪褌
    if dealer_score > 21:
        # 袛懈谢械褉 锌械褉械斜芯褉 - 懈谐褉芯泻 胁褘懈谐褉邪谢
        multiplier = 1.97  # 袣芯褝褎褎懈褑懈械薪褌 胁褘懈谐褉褘褕邪
        win_amount = int(game_data['bet'] * multiplier)
        
        user_data['balance'] += win_amount
        user_data['games_played'] += 1
        user_data['wins'] += 1
        user_data['won_amount'] += win_amount - game_data['bet']
        
        result_text = (
            f"{user_link}\n"
            f"馃く 21 路 袩芯斜械写邪! 鉁匼n"
            f"路路路路路路路路路路路路路路路路路路路路路\n"
            f"馃捀 小褌邪胁泻邪: {format_number(game_data['bet'])} VsCoin\n"
            f"馃挵 袙褘懈谐褉褘褕: x{multiplier} / {format_number(win_amount)} VsCoin\n\n"
            f"馃さ鈥嶁檪 袛懈谢械褉:\n"
            f"{dealer_cards_display} | {dealer_score}\n"
            f"路路路路路路路路路路路路\n"
            f"馃 孝褘:\n"
            f"{player_cards_display} | {player_score}\n\n"
            f"馃帀 孝褘 锌芯斜械写懈谢! 校 写懈谢械褉邪 锌械褉械斜芯褉."
        )
        
    elif player_score > dealer_score:
        # 袠谐褉芯泻 胁褘懈谐褉邪谢
        multiplier = 1.97
        win_amount = int(game_data['bet'] * multiplier)
        
        user_data['balance'] += win_amount
        user_data['games_played'] += 1
        user_data['wins'] += 1
        user_data['won_amount'] += win_amount - game_data['bet']
        
        result_text = (
            f"{user_link}\n"
            f"馃く 21 路 袩芯斜械写邪! 鉁匼n"
            f"路路路路路路路路路路路路路路路路路路路路路\n"
            f"馃捀 小褌邪胁泻邪: {format_number(game_data['bet'])} VsCoin\n"
            f"馃挵 袙褘懈谐褉褘褕: x{multiplier} / {format_number(win_amount)} VsCoin\n\n"
            f"馃さ鈥嶁檪 袛懈谢械褉:\n"
            f"{dealer_cards_display} | {dealer_score}\n"
            f"路路路路路路路路路路路路\n"
            f"馃 孝褘:\n"
            f"{player_cards_display} | {player_score}\n\n"
            f"馃帀 孝褘 锌芯斜械写懈谢! 校 褌械斜褟 斜芯谢褜褕械 芯褔泻芯胁."
        )
        
    elif player_score == dealer_score:
        # 袧懈褔褜褟
        user_data['balance'] += game_data['bet']  # 袙芯蟹胁褉邪褖邪械屑 褋褌邪胁泻褍
        
        result_text = (
            f"{user_link}\n"
            f"馃 21 路 袧懈褔褜褟!\n"
            f"路路路路路路路路路路路路路路路路路路路路路\n"
            f"馃捀 小褌邪胁泻邪: {format_number(game_data['bet'])} VsCoin\n\n"
            f"馃さ鈥嶁檪 袛懈谢械褉:\n"
            f"{dealer_cards_display} | {dealer_score}\n"
            f"路路路路路路路路路路路路\n"
            f"馃 孝褘:\n"
            f"{player_cards_display} | {player_score}\n\n"
            f"馃 袪邪胁薪褘泄 褋褔褢褌! 小褌邪胁泻邪 胁芯蟹胁褉邪褖械薪邪."
        )
        
    else:
        # 袛懈谢械褉 胁褘懈谐褉邪谢
        user_data['games_played'] += 1
        user_data['losses'] += 1
        user_data['lost_amount'] += game_data['bet']
        
        result_text = (
            f"{user_link}\n"
            f"馃槬 21 路 袩褉芯懈谐褉褘褕!\n"
            f"路路路路路路路路路路路路路路路路路路路路路\n"
            f"馃捀 小褌邪胁泻邪: {format_number(game_data['bet'])} VsCoin\n\n"
            f"馃さ鈥嶁檪 袛懈谢械褉:\n"
            f"{dealer_cards_display} | {dealer_score}\n"
            f"路路路路路路路路路路路路\n"
            f"馃 孝褘:\n"
            f"{player_cards_display} | {player_score}\n\n"
            f"馃様 袧械 锌芯胁械蟹谢芯! 校 写懈谢械褉邪 斜芯谢褜褕械."
        )
    
    await query.edit_message_text(result_text, parse_mode=ParseMode.HTML)
    
    # 小芯褏褉邪薪褟械屑 懈蟹屑械薪械薪懈褟 懈 芯褔懈褖邪械屑 懈谐褉褍
    db.update_user(user.id, user_data)
    del context.user_data[game_key]

# ============== 袣校袘袠袣 - 袠小袩袪袗袙袥袝袧袧袗携 袙袝袪小袠携 ==============

async def cubes_game(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """袠谐褉邪 胁 泻褍斜懈泻"""
    user = update.effective_user
    user_data = db.get_user(user.id)
    
    # 袝褋谢懈 薪械褌 邪褉谐褍屑械薪褌芯胁 - 锌芯泻邪蟹褘胁邪械屑 屑械薪褞 褋 胁褘斜芯褉芯屑 褋褌邪胁泻懈
    if len(context.args) < 1:
        keyboard = [
            [InlineKeyboardButton("馃幉 袠谐褉邪褌褜 (胁胁械褋褌懈 褋褌邪胁泻褍)", callback_data="cubes_start")]
        ]
        reply_markup = InlineKeyboardMarkup(keyboard)
        
        await update.message.reply_text(
            f"馃幉 <b>袠谐褉邪 胁 泻褍斜懈泻</b>\n\n"
            f"馃搳 <b>袣芯褝褎褎懈褑懈械薪褌褘:</b>\n"
            f"<code>馃幆 效懈褋谢芯 (1-6) - 脳5.8</code>\n"
            f"<code>鈿� 效械褌薪芯械 - 脳1.9</code>\n"
            f"<code>鈿� 袧械褔械褌薪芯械 - 脳1.9</code>\n"
            f"<code>馃幆 袪邪胁薪芯 3 - 脳5.8</code>\n"
            f"<code>馃搲 袦械薪褜褕械 3 - 脳2.7</code>\n"
            f"<code>馃搱 袘芯谢褜褕械 3 - 脳2.1</code>\n\n"
            f"<b>袠褋锌芯谢褜蟹芯胁邪薪懈械:</b>\n"
            f"<code>/泻褍斜懈泻 [褋褌邪胁泻邪]</code> - 蟹邪褌械屑 胁褘斜械褉懈褌械 褉械卸懈屑\n"
            f"袠谢懈 褋褉邪蟹褍: <code>/泻褍斜懈泻 [褋褌邪胁泻邪] [褔懈褋谢芯/褉械卸懈屑]</code>",
            parse_mode=ParseMode.HTML,
            reply_markup=reply_markup
        )
        return
    
    # 袩芯谢褍褔邪械屑 褋褌邪胁泻褍
    try:
        bet_text = context.args[0]
        bet = parse_bet(bet_text, user_data['balance'])
        
        if bet <= 0:
            await update.message.reply_text("鉂� 小褌邪胁泻邪 写芯谢卸薪邪 斜褘褌褜 斜芯谢褜褕械 0!")
            return
            
        if user_data['balance'] < bet:
            await update.message.reply_text(f"鉂� 袧械写芯褋褌邪褌芯褔薪芯 褋褉械写褋褌胁! 袛芯褋褌褍锌薪芯: {format_number(user_data['balance'])}")
            return
    except Exception as e:
        print(f"袨褕懈斜泻邪 锌邪褉褋懈薪谐邪 褋褌邪胁泻懈: {e}")
        await update.message.reply_text("鉂� 袧械胁械褉薪褘泄 褎芯褉屑邪褌 褋褌邪胁泻懈! 袠褋锌芯谢褜蟹褍泄褌械: /泻褍斜懈泻 [褋褌邪胁泻邪]")
        return
    
    # 袝褋谢懈 械褋褌褜 胁褌芯褉芯泄 邪褉谐褍屑械薪褌 - 褋褉邪蟹褍 蟹邪锌褍褋泻邪械屑 懈谐褉褍
    if len(context.args) >= 2:
        mode_text = ' '.join(context.args[1:]).lower()
        
        # 袨斜褉邪斜芯褌泻邪 褉邪蟹薪褘褏 褎芯褉屑邪褌芯胁
        if mode_text.isdigit() and 1 <= int(mode_text) <= 6:
            number = int(mode_text)
            await play_cubes_direct(update, context, user, user_data, bet, 'number', number)
        elif mode_text in ['褔械褌薪芯械', '褔械褌', '褔褢褌薪芯械', '褔械褌薪', '褔褢褌', 'even']:
            await play_cubes_direct(update, context, user, user_data, bet, 'even', None)
        elif mode_text in ['薪械褔械褌薪芯械', '薪械褔械褌', '薪械褔褢褌薪芯械', '薪械褔械褌薪', '薪械褔褢褌', 'odd']:
            await play_cubes_direct(update, context, user, user_data, bet, 'odd', None)
        elif mode_text in ['褉邪胁薪芯3', '褉邪胁薪芯 3', '=3', '==3', '褉邪胁薪芯3锔忊儯', 'equals3']:
            await play_cubes_direct(update, context, user, user_data, bet, 'equals_3', None)
        elif mode_text in ['屑械薪褜褕械3', '屑械薪褜褕械 3', '<3', '屑械薪褜褕械3锔忊儯', '屑械薪3', 'less3']:
            await play_cubes_direct(update, context, user, user_data, bet, 'less_3', None)
        elif mode_text in ['斜芯谢褜褕械3', '斜芯谢褜褕械 3', '>3', '斜芯谢褜褕械3锔忊儯', '斜芯谢3', 'more3']:
            await play_cubes_direct(update, context, user, user_data, bet, 'more_3', None)
        else:
            await update.message.reply_text("鉂� 袧械懈蟹胁械褋褌薪褘泄 褉械卸懈屑. 袠褋锌芯谢褜蟹褍泄褌械: 褔懈褋谢芯 (1-6), 褔械褌薪芯械, 薪械褔械褌薪芯械, 褉邪胁薪芯3, 屑械薪褜褕械3, 斜芯谢褜褕械3")
        return
    
    # 袩芯泻邪蟹褘胁邪械屑 胁褘斜芯褉 褉械卸懈屑邪 褋 胁褘斜褉邪薪薪芯泄 褋褌邪胁泻芯泄
    await show_mode_selection(update.message, user, bet)

async def show_mode_selection(message, user, bet):
    """袩芯泻邪蟹邪褌褜 胁褘斜芯褉 褉械卸懈屑邪 懈谐褉褘"""
    keyboard = [
        [InlineKeyboardButton("馃幉 袙褘斜褉邪褌褜 褔懈褋谢芯 (1-6)", callback_data=f"cubes_mode_number_{bet}")],
        [InlineKeyboardButton("鈿� 效械褌薪芯械 (脳1.9)", callback_data=f"cubes_mode_even_{bet}")],
        [InlineKeyboardButton("鈿� 袧械褔械褌薪芯械 (脳1.9)", callback_data=f"cubes_mode_odd_{bet}")],
        [InlineKeyboardButton("馃幆 袪邪胁薪芯 3 (脳5.8)", callback_data=f"cubes_mode_equals3_{bet}")],
        [InlineKeyboardButton("馃搲 袦械薪褜褕械 3 (脳2.7)", callback_data=f"cubes_mode_less3_{bet}")],
        [InlineKeyboardButton("馃搱 袘芯谢褜褕械 3 (脳2.1)", callback_data=f"cubes_mode_more3_{bet}")]
    ]
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    await message.reply_text(
        f"{user.full_name}\n"
        f"馃幉 袣褍斜懈泻 路 胁褘斜械褉懈 褉械卸懈屑!\n"
        f"路路路路路路路路路路路路路路路路路路路路路\n"
        f"馃捀 小褌邪胁泻邪: {format_number(bet)} Vscoin\n\n"
        f"袙褘斜械褉懈褌械 胁邪褉懈邪薪褌 懈谐褉褘:",
        reply_markup=reply_markup
    )

async def cubes_callback(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """袨斜褉邪斜芯褌褔懈泻 泻薪芯锌芯泻 泻褍斜懈泻邪"""
    query = update.callback_query
    await query.answer()
    
    user = query.from_user
    user_data = db.get_user(user.id)
    data = query.data
    
    # 袧邪褔邪谢芯 懈谐褉褘 - 蟹邪锌褉芯褋 褋褌邪胁泻懈
    if data == "cubes_start":
        await query.edit_message_text(
            f"馃幉 <b>袙胁械写懈褌械 褋褌邪胁泻褍:</b>\n\n"
            f"袠褋锌芯谢褜蟹褍泄褌械 泻芯屑邪薪写褍:\n"
            f"<code>/泻褍斜懈泻 [褋褌邪胁泻邪]</code>\n\n"
            f"袧邪锌褉懈屑械褉: <code>/泻褍斜懈泻 100</code>",
            parse_mode=ParseMode.HTML
        )
        return
    
    # 袙褘斜芯褉 褉械卸懈屑邪 (number, even, odd, equals3, less3, more3)
    if data.startswith("cubes_mode_"):
        try:
            parts = data.split('_')
            mode = parts[2]  # number, even, odd, equals3, less3, more3
            bet = int(parts[3])
            
            # 袩褉芯胁械褉褟械屑 斜邪谢邪薪褋
            if user_data['balance'] < bet:
                await query.answer(f"鉂� 袧械写芯褋褌邪褌芯褔薪芯 褋褉械写褋褌胁! 袛芯褋褌褍锌薪芯: {format_number(user_data['balance'])}", show_alert=True)
                return
            
            # 袝褋谢懈 胁褘斜褉邪薪 褉械卸懈屑 "褔懈褋谢芯" - 锌芯泻邪蟹褘胁邪械屑 胁褘斜芯褉 褔懈褋谢邪
            if mode == "number":
                keyboard = [
                    [
                        InlineKeyboardButton("1锔忊儯", callback_data=f"cubes_play_number_{bet}_1"),
                        InlineKeyboardButton("2锔忊儯", callback_data=f"cubes_play_number_{bet}_2"),
                        InlineKeyboardButton("3锔忊儯", callback_data=f"cubes_play_number_{bet}_3")
                    ],
                    [
                        InlineKeyboardButton("4锔忊儯", callback_data=f"cubes_play_number_{bet}_4"),
                        InlineKeyboardButton("5锔忊儯", callback_data=f"cubes_play_number_{bet}_5"),
                        InlineKeyboardButton("6锔忊儯", callback_data=f"cubes_play_number_{bet}_6")
                    ],
                    [InlineKeyboardButton("馃敊 袧邪蟹邪写", callback_data=f"cubes_back_{bet}")]
                ]
                reply_markup = InlineKeyboardMarkup(keyboard)
                
                await query.edit_message_text(
                    f"{user.full_name}\n"
                    f"馃幉 袣褍斜懈泻 路 胁褘斜械褉懈 褔懈褋谢芯!\n"
                    f"路路路路路路路路路路路路路路路路路路路路路\n"
                    f"馃捀 小褌邪胁泻邪: {format_number(bet)} Vscoin\n\n"
                    f"袙褘斜械褉懈褌械 褔懈褋谢芯 芯褌 1 写芯 6 (脳5.8):",
                    reply_markup=reply_markup
                )
            else:
                # 袛谢褟 写褉褍谐懈褏 褉械卸懈屑芯胁 - 褋褉邪蟹褍 蟹邪锌褍褋泻邪械屑 懈谐褉褍
                mode_map = {
                    'even': ('even', None),
                    'odd': ('odd', None),
                    'equals3': ('equals_3', None),
                    'less3': ('less_3', None),
                    'more3': ('more_3', None)
                }
                
                if mode in mode_map:
                    actual_mode, number = mode_map[mode]
                    await play_cubes_game(query, context, user, user_data, bet, actual_mode, number)
                else:
                    await query.answer("鉂� 袧械懈蟹胁械褋褌薪褘泄 褉械卸懈屑", show_alert=True)
                    
        except Exception as e:
            print(f"袨褕懈斜泻邪 胁 cubes_mode_: {e}")
            await query.answer("鉂� 袨褕懈斜泻邪 胁 写邪薪薪褘褏", show_alert=True)
        return
    
    # 袙褘斜芯褉 泻芯薪泻褉械褌薪芯谐芯 褔懈褋谢邪
    if data.startswith("cubes_play_number_"):
        try:
            parts = data.split('_')
            bet = int(parts[3])
            number = int(parts[4])
            
            if number < 1 or number > 6:
                await query.answer("鉂� 效懈褋谢芯 写芯谢卸薪芯 斜褘褌褜 芯褌 1 写芯 6", show_alert=True)
                return
            
            # 袩褉芯胁械褉褟械屑 斜邪谢邪薪褋
            if user_data['balance'] < bet:
                await query.answer(f"鉂� 袧械写芯褋褌邪褌芯褔薪芯 褋褉械写褋褌胁! 袛芯褋褌褍锌薪芯: {format_number(user_data['balance'])}", show_alert=True)
                return
            
            # 袟邪锌褍褋泻邪械屑 懈谐褉褍
            await play_cubes_game(query, context, user, user_data, bet, 'number', number)
            
        except Exception as e:
            print(f"袨褕懈斜泻邪 胁 cubes_play_number_: {e}")
            await query.answer("鉂� 袨褕懈斜泻邪 胁 写邪薪薪褘褏", show_alert=True)
        return
    
    # 袙芯蟹胁褉邪褌 泻 胁褘斜芯褉褍 褉械卸懈屑邪
    if data.startswith("cubes_back_"):
        try:
            bet = int(data.split('_')[2])
            await show_mode_selection(query.message, user, bet)
        except:
            await query.answer("鉂� 袨褕懈斜泻邪", show_alert=True)
        return

async def play_cubes_game(query, context, user, user_data, bet, mode, number=None):
    """袟邪锌褍褋泻 懈谐褉褘 懈蟹 callback"""
    # 小锌懈褋褘胁邪械屑 褋褌邪胁泻褍
    user_data['balance'] -= bet
    db.update_user(user.id, user_data)
    
    # 校写邪谢褟械屑 褋芯芯斜褖械薪懈械 褋 泻薪芯锌泻邪屑懈
    await query.message.delete()
    
    # 袨褌锌褉邪胁谢褟械屑 邪薪懈屑邪褑懈褞 泻褍斜懈泻邪
    animation_msg = await context.bot.send_dice(
        chat_id=query.message.chat_id,
        emoji="馃幉"
    )
    await asyncio.sleep(4)
    
    # 袨斜褉邪斜邪褌褘胁邪械屑 褉械蟹褍谢褜褌邪褌
    await process_cubes_result(query, context, user, user_data, bet, mode, number, animation_msg.dice.value)

async def play_cubes_direct(update: Update, context: ContextTypes.DEFAULT_TYPE, user, user_data, bet, mode, number=None):
    """袩褉褟屑芯泄 蟹邪锌褍褋泻 懈谐褉褘 懈蟹 泻芯屑邪薪写褘"""
    # 小锌懈褋褘胁邪械屑 褋褌邪胁泻褍
    user_data['balance'] -= bet
    db.update_user(user.id, user_data)
    
    # 袨褌锌褉邪胁谢褟械屑 邪薪懈屑邪褑懈褞 泻褍斜懈泻邪
    animation_msg = await context.bot.send_dice(
        chat_id=update.effective_chat.id,
        emoji="馃幉"
    )
    await asyncio.sleep(4)
    
    # 袨斜褉邪斜邪褌褘胁邪械屑 褉械蟹褍谢褜褌邪褌
    await process_cubes_result_message(update.message, context, user, user_data, bet, mode, number, animation_msg.dice.value)

async def process_cubes_result(query, context, user, user_data, bet, mode, number, dice_value):
    """袨斜褉邪斜芯褌泻邪 褉械蟹褍谢褜褌邪褌邪 懈蟹 callback"""
    result_emoji = get_number_emoji(dice_value)
    choice_text = get_choice_text(mode, number)
    
    # 袩褉芯胁械褉褟械屑 胁褘懈谐褉褘褕
    is_win, win_multiplier = check_win(mode, number, dice_value)
    
    # 袪械蟹褍谢褜褌邪褌
    if is_win:
        win_amount = int(bet * win_multiplier)
        user_data['balance'] += win_amount
        user_data['games_played'] += 1
        user_data['wins'] += 1
        user_data['won_amount'] += (win_amount - bet)
        
        message = (
            f"{user.full_name}\n"
            f"馃帀 袣褍斜懈泻 路 袩芯斜械写邪! 鉁匼n"
            f"路路路路路路路路路路路路路路路路路路路路路\n"
            f"馃捀 小褌邪胁泻邪: {format_number(bet)} Vscoin\n"
            f"馃幉 袙褘斜褉邪薪芯: {choice_text}\n"
            f"馃挵 袙褘懈谐褉褘褕: 脳{win_multiplier} / {format_number(win_amount)} Vscoin\n"
            f"路路路路路路路路路路路路\n"
            f"鈿★笍 袙褘锌邪谢芯: {result_emoji}"
        )
    else:
        user_data['games_played'] += 1
        user_data['losses'] += 1
        user_data['lost_amount'] += bet
        
        message = (
            f"{user.full_name}\n"
            f"馃洃 袣褍斜懈泻 路 袩褉芯懈谐褉褘褕!\n"
            f"路路路路路路路路路路路路路路路路路路路路路\n"
            f"馃捀 小褌邪胁泻邪: {format_number(bet)} Vscoin\n"
            f"馃幉 袙褘斜褉邪薪芯: {choice_text}\n"
            f"路路路路路路路路路路路路\n"
            f"鈿★笍 袙褘锌邪谢芯: {result_emoji}"
        )
    
    db.update_user(user.id, user_data)
    
    # 袨褌锌褉邪胁谢褟械屑 褉械蟹褍谢褜褌邪褌
    await context.bot.send_message(
        chat_id=query.message.chat_id,
        text=message
    )

async def process_cubes_result_message(message, context, user, user_data, bet, mode, number, dice_value):
    """袨斜褉邪斜芯褌泻邪 褉械蟹褍谢褜褌邪褌邪 懈蟹 褋芯芯斜褖械薪懈褟"""
    result_emoji = get_number_emoji(dice_value)
    choice_text = get_choice_text(mode, number)
    
    # 袩褉芯胁械褉褟械屑 胁褘懈谐褉褘褕
    is_win, win_multiplier = check_win(mode, number, dice_value)
    
    # 袪械蟹褍谢褜褌邪褌
    if is_win:
        win_amount = int(bet * win_multiplier)
        user_data['balance'] += win_amount
        user_data['games_played'] += 1
        user_data['wins'] += 1
        user_data['won_amount'] += (win_amount - bet)
        
        message_text = (
            f"{user.full_name}\n"
            f"馃帀 袣褍斜懈泻 路 袩芯斜械写邪! 鉁匼n"
            f"路路路路路路路路路路路路路路路路路路路路路\n"
            f"馃捀 小褌邪胁泻邪: {format_number(bet)} Vscoin\n"
            f"馃幉 袙褘斜褉邪薪芯: {choice_text}\n"
            f"馃挵 袙褘懈谐褉褘褕: 脳{win_multiplier} / {format_number(win_amount)} Vscoin\n"
            f"路路路路路路路路路路路路\n"
            f"鈿★笍 袙褘锌邪谢芯: {result_emoji}"
        )
    else:
        user_data['games_played'] += 1
        user_data['losses'] += 1
        user_data['lost_amount'] += bet
        
        message_text = (
            f"{user.full_name}\n"
            f"馃洃 袣褍斜懈泻 路 袩褉芯懈谐褉褘褕!\n"
            f"路路路路路路路路路路路路路路路路路路路路路\n"
            f"馃捀 小褌邪胁泻邪: {format_number(bet)} Vscoin\n"
            f"馃幉 袙褘斜褉邪薪芯: {choice_text}\n"
            f"路路路路路路路路路路路路\n"
            f"鈿★笍 袙褘锌邪谢芯: {result_emoji}"
        )
    
    db.update_user(user.id, user_data)
    
    # 袨褌锌褉邪胁谢褟械屑 褉械蟹褍谢褜褌邪褌
    await message.reply_text(message_text)

def check_win(mode, number, dice_value):
    """袩褉芯胁械褉懈褌褜 胁褘懈谐褉褘褕"""
    if mode == 'number':
        return (dice_value == number), 5.8
    elif mode == 'even':
        return (dice_value % 2 == 0), 1.9
    elif mode == 'odd':
        return (dice_value % 2 == 1), 1.9
    elif mode == 'equals_3':
        return (dice_value == 3), 5.8
    elif mode == 'less_3':
        return (dice_value < 3), 2.7
    elif mode == 'more_3':
        return (dice_value > 3), 2.1
    return False, 1.0

def get_choice_text(mode, number):
    """袩芯谢褍褔懈褌褜 褌械泻褋褌 胁褘斜芯褉邪"""
    if mode == 'number':
        return f"{get_number_emoji(number)} (褔懈褋谢芯 {number})"
    elif mode == 'even':
        return "褔械褌薪芯械 鈿�"
    elif mode == 'odd':
        return "薪械褔械褌薪芯械 鈿�"
    elif mode == 'equals_3':
        return "褉邪胁薪芯 3 馃幆"
    elif mode == 'less_3':
        return "屑械薪褜褕械 3 馃搲"
    elif mode == 'more_3':
        return "斜芯谢褜褕械 3 馃搱"
    return "薪械懈蟹胁械褋褌薪芯"

def get_number_emoji(number):
    """袩芯谢褍褔懈褌褜 褝屑芯写蟹懈 写谢褟 褔懈褋谢邪"""
    emoji_map = {
        1: "1锔忊儯",
        2: "2锔忊儯",
        3: "3锔忊儯",
        4: "4锔忊儯",
        5: "5锔忊儯",
        6: "6锔忊儯"
    }
    return emoji_map.get(number, "馃幉")

async def allin_game(update: Update, context: ContextTypes.DEFAULT_TYPE):
    user = update.effective_user
    user_data = db.get_user(user.id)
    
    if user_data.get('banned', False):
        await update.message.reply_text("袙褘 蟹邪斜邪薪械薪褘 懈 薪械 屑芯卸械褌械 懈谐褉邪褌褜")
        return
    
    bet = user_data['balance']
    
    if bet <= 0:
        await update.message.reply_text("袧械写芯褋褌邪褌芯褔薪芯 褋褉械写褋褌胁")
        return
    
    user_data['balance'] -= bet
    db.update_user(user.id, user_data)
    
    is_win = random.random() < 0.5
    
    if is_win:
        win_amount = bet * 2
        user_data['balance'] += win_amount
        user_data['games_played'] += 1
        user_data['wins'] += 1
        user_data['won_amount'] += win_amount
        
        result_text = (
            f"馃挵 袠谐褉邪 '袧邪 胁褋械'\n\n"
            f"小褌邪胁泻邪: {format_number(bet)} Vscoin\n\n"
            f"馃帀 袩芯蟹写褉邪胁谢褟械屑! 袙褘 胁褘懈谐褉邪谢懈!\n"
            f"馃挵 袙褘懈谐褉褘褕: {format_number(win_amount)} Vscoin\n"
            f"馃挵 袧芯胁褘泄 斜邪谢邪薪褋: {format_number(user_data['balance'])} Vscoin"
        )
    else:
        user_data['games_played'] += 1
        user_data['losses'] += 1
        user_data['lost_amount'] += bet
        
        result_text = (
            f"馃挵 袠谐褉邪 '袧邪 胁褋械'\n\n"
            f"小褌邪胁泻邪: {format_number(bet)} Vscoin\n\n"
            f"馃捀 袣 褋芯卸邪谢械薪懈褞, 胁褘 锌褉芯懈谐褉邪谢懈\n"
            f"馃捀 袩褉芯懈谐褉褘褕: {format_number(bet)} Vscoin\n"
            f"馃挵 袧芯胁褘泄 斜邪谢邪薪褋: {format_number(user_data['balance'])} Vscoin"
        )
    
    db.update_user(user.id, user_data)
    await update.message.reply_text(result_text)


# 1. 袨斜薪芯胁懈褌械 泻芯薪褋褌邪薪褌褘 (写芯斜邪胁褜褌械 胁 薪邪褔邪谢芯 褎邪泄谢邪 锌芯褋谢械 写褉褍谐懈褏 泻芯薪褋褌邪薪褌):
GOLD_MULTIPLIERS = [2, 4, 8, 16, 32, 64, 128, 256, 512, 1024, 2048, 4096]

# 2. 袧芯胁邪褟 褎褍薪泻褑懈褟 gold_game:
async def gold_game(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """袠谐褉邪 胁 蟹芯谢芯褌芯 褋 薪芯胁褘屑 写懈蟹邪泄薪芯屑"""
    user = update.effective_user
    user_data = db.get_user(user.id)
    
    if user_data.get('banned', False):
        await update.message.reply_text("鉂� 袙褘 蟹邪斜邪薪械薪褘 懈 薪械 屑芯卸械褌械 懈谐褉邪褌褜!")
        return
    
    if len(context.args) < 1:
        help_text = (
            "馃煛 <b>袠谐褉邪 '袟芯谢芯褌芯'</b>\n\n"
            "馃幆 <b>袩褉邪胁懈谢邪:</b>\n"
            "鈥� 袙 泻邪卸写芯泄 褋褌褉芯泻械 褋泻褉褘褌褘 蟹芯谢芯褌芯 (馃挵) 懈 锌械褌邪褉写邪 (馃Ж)\n"
            "鈥� 袙褘斜懈褉邪泄褌械 谢械胁芯 懈谢懈 锌褉邪胁芯 褔褌芯斜褘 薪邪泄褌懈 蟹芯谢芯褌芯\n"
            "鈥� 效械屑 写邪谢褜褕械 锌褉芯写胁懈薪械褌械褋褜, 褌械屑 胁褘褕械 屑薪芯卸懈褌械谢褜!\n\n"
            "馃摑 <b>肖芯褉屑邪褌:</b> <code>/蟹芯谢芯褌芯 [褋褌邪胁泻邪]</code>\n\n"
            "<b>袩褉懈屑械褉褘:</b>\n"
            "<code>/蟹芯谢芯褌芯 100</code>\n"
            "<code>/蟹芯谢芯褌芯 1泻</code>"
        )
        await update.message.reply_text(help_text, parse_mode=ParseMode.HTML)
        return
    
    try:
        bet = parse_bet(context.args[0], user_data['balance'])
    except:
        await update.message.reply_text("鉂� 袧械胁械褉薪褘泄 褎芯褉屑邪褌 褋褌邪胁泻懈! 袩褉懈屑械褉: /蟹芯谢芯褌芯 100")
        return
    
    if bet <= 0:
        await update.message.reply_text("鉂� 小褌邪胁泻邪 写芯谢卸薪邪 斜褘褌褜 斜芯谢褜褕械 0!")
        return
    
    if user_data['balance'] < bet:
        await update.message.reply_text(f"鉂� 袧械写芯褋褌邪褌芯褔薪芯 褋褉械写褋褌胁! 袛芯褋褌褍锌薪芯: {format_number(user_data['balance'])}")
        return
    
    # 小锌懈褋褘胁邪械屑 褋褌邪胁泻褍
    user_data['balance'] -= bet
    db.update_user(user.id, user_data)
    
    # 袚械薪械褉懈褉褍械屑 锌芯蟹懈褑懈懈 锌械褌邪褉写 写谢褟 12 褍褉芯胁薪械泄 (褋谢褍褔邪泄薪芯 谢械胁芯 懈谢懈 锌褉邪胁芯)
    mine_positions = [random.choice([0, 1]) for _ in range(12)]  # 0 = 锌械褌邪褉写邪 褋谢械胁邪, 1 = 锌械褌邪褉写邪 褋锌褉邪胁邪
    
    # 小芯蟹写邪械屑 懈谐褉褍
    game_data = {
        'type': 'gold',
        'bet': bet,
        'mine_positions': mine_positions,
        'current_level': 0,  # 薪邪褔懈薪邪械屑 褋 褍褉芯胁薪褟 0
        'selected_cells': [],  # 胁褘斜褉邪薪薪褘械 泻谢械褌泻懈 薪邪 泻邪卸写芯屑 褍褉芯胁薪械
        'game_state': 'playing',
        'user_id': user.id,
        'message_id': None
    }
    
    # 小芯褏褉邪薪褟械屑 懈谐褉褍 胁 context 写谢褟 callback
    game_id = f"gold_{user.id}_{int(time.time())}"
    context.user_data[game_id] = game_data
    
    # 小芯褏褉邪薪褟械屑 懈谐褉褍 胁 袘袛
    user_data['active_game'] = game_data
    db.update_user(user.id, user_data)
    
    # 小芯蟹写邪械屑 褋芯芯斜褖械薪懈械 褋 锌芯谢械屑
    await show_gold_game(update, context, user, game_data, game_id)

async def show_gold_game(update: Update, context: ContextTypes.DEFAULT_TYPE, user, game_data, game_id=None):
    """袩芯泻邪蟹邪褌褜 褌械泻褍褖械械 褋芯褋褌芯褟薪懈械 懈谐褉褘 胁 蟹芯谢芯褌芯"""
    user_link = f'<a href="tg://user?id={user.id}">{user.full_name}</a>'
    
    # 孝械泻褋褌 褋芯芯斜褖械薪懈褟
    if game_data['current_level'] == 0:
        status = "馃煛 袟芯谢芯褌芯 路 薪邪褔薪懈 懈谐褉褍!"
        current_multiplier = 1
    else:
        current_multiplier = GOLD_MULTIPLIERS[game_data['current_level'] - 1]
        win_amount = int(game_data['bet'] * current_multiplier)
        status = f"鈿滐笍 袟芯谢芯褌芯 路 懈谐褉邪 懈写褢褌.\n路路路路路路路路路路路路路路路路路路路路路\n馃捀 小褌邪胁泻邪: {game_data['bet']} VsCoin\n馃挵 袙褘懈谐褉褘褕: 褏{current_multiplier} / {format_number(win_amount)} VsCoin"
    
    message_text = f"{user_link}\n{status}\n\n"
    
    # 小芯蟹写邪械屑 锌芯谢械 12 褋褌褉芯泻
    for level in range(11, -1, -1):  # 芯褌 11 写芯 0 (褋胁械褉褏褍 胁薪懈蟹)
        if level < game_data['current_level']:
            # 袩褉芯泄写械薪薪褘械 褍褉芯胁薪懈
            if game_data['selected_cells'][level] == 'left':
                # 袠谐褉芯泻 胁褘斜褉邪谢 谢械胁芯
                if game_data['mine_positions'][level] == 0:
                    # 袩械褌邪褉写邪 斜褘谢邪 褋谢械胁邪 -> 薪芯 懈谐褉芯泻 胁褘斜褉邪谢 谢械胁芯 懈 锌褉芯懈谐褉邪谢 斜褘
                    left_cell = '馃Ж'
                    right_cell = '馃捀'
                else:
                    # 袟芯谢芯褌芯 斜褘谢芯 褋锌褉邪胁邪 -> 懈谐褉芯泻 胁褘斜褉邪谢 谢械胁芯 懈 锌褉芯懈谐褉邪谢 斜褘
                    left_cell = '馃捀'
                    right_cell = '馃Ж'
            else:
                # 袠谐褉芯泻 胁褘斜褉邪谢 锌褉邪胁芯
                if game_data['mine_positions'][level] == 0:
                    # 袩械褌邪褉写邪 褋谢械胁邪, 蟹芯谢芯褌芯 褋锌褉邪胁邪 -> 褍褋锌械褏
                    left_cell = '馃Ж'
                    right_cell = '馃挵'
                else:
                    # 袩械褌邪褉写邪 褋锌褉邪胁邪 -> 懈谐褉芯泻 胁褘斜褉邪谢 锌褉邪胁芯 懈 锌褉芯懈谐褉邪谢 斜褘
                    left_cell = '馃捀'
                    right_cell = '馃Ж'
        elif level == game_data['current_level'] and game_data['game_state'] == 'playing':
            # 孝械泻褍褖懈泄 褍褉芯胁械薪褜, 薪褍卸薪芯 褋写械谢邪褌褜 胁褘斜芯褉
            left_cell = '鉂�'
            right_cell = '鉂�'
        else:
            # 袘褍写褍褖懈械 褍褉芯胁薪懈 - 薪械 胁褘斜褉邪薪褘 懈谐褉芯泻芯屑
            left_cell = '鉂�'
            right_cell = '鉂�'
        
        multiplier = GOLD_MULTIPLIERS[level]
        win_for_level = format_number(int(game_data['bet'] * multiplier))
        message_text += f"|{left_cell}|{right_cell}| {win_for_level} VsCoin ({multiplier}x)\n"
    
    # 小芯蟹写邪械屑 泻谢邪胁懈邪褌褍褉褍
    keyboard = []
    
    if game_data['game_state'] == 'playing':
        # 袣薪芯锌泻懈 写谢褟 胁褘斜芯褉邪
        row1 = []
        row2 = []
        
        if game_data['current_level'] < 12:
            # 袛芯斜邪胁谢褟械屑 game_id 胁 callback_data
            row1.append(InlineKeyboardButton("猬咃笍 袥械胁芯", callback_data=f"gold_left_{game_id}"))
            row1.append(InlineKeyboardButton("鉃★笍 袩褉邪胁芯", callback_data=f"gold_right_{game_id}"))
        
        if row1:
            keyboard.append(row1)
        
        if game_data['current_level'] > 0:
            current_multiplier = GOLD_MULTIPLIERS[game_data['current_level'] - 1]
            win_amount = int(game_data['bet'] * current_multiplier)
            row2.append(InlineKeyboardButton(f"馃挵 袟邪斜褉邪褌褜 {format_number(win_amount)} VsCoin", callback_data=f"gold_cashout_{game_id}"))
        
        if row2:
            keyboard.append(row2)
        
        keyboard.append([InlineKeyboardButton("鉂� 袨褌屑械薪懈褌褜", callback_data=f"gold_cancel_{game_id}")])
    
    elif game_data['game_state'] == 'won':
        keyboard.append([InlineKeyboardButton("鉁� 袠谐褉邪 蟹邪胁械褉褕械薪邪", callback_data=f"gold_finished_{game_id}")])
    elif game_data['game_state'] == 'lost':
        keyboard.append([InlineKeyboardButton("馃挜 袠谐褉邪 蟹邪胁械褉褕械薪邪", callback_data=f"gold_finished_{game_id}")])
    
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    if update.callback_query:
        await update.callback_query.edit_message_text(
            message_text,
            parse_mode=ParseMode.HTML,
            reply_markup=reply_markup
        )
    else:
        message = await update.message.reply_text(
            message_text,
            parse_mode=ParseMode.HTML,
            reply_markup=reply_markup
        )
        # 小芯褏褉邪薪褟械屑 ID 褋芯芯斜褖械薪懈褟
        if game_id and game_id in context.user_data:
            context.user_data[game_id]['message_id'] = message.message_id

# 3. 袧芯胁褘泄 芯斜褉邪斜芯褌褔懈泻 gold_callback:
async def gold_callback(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """袨斜褉邪斜芯褌褔懈泻 懈谐褉褘 胁 蟹芯谢芯褌芯"""
    query = update.callback_query
    user = query.from_user
    data = query.data
    
    await query.answer()
    
    # 袠蟹胁谢械泻邪械屑 action 懈 game_id 懈蟹 callback_data
    parts = data.split('_')
    if len(parts) < 3:
        await query.answer("鉂� 袨褕懈斜泻邪 胁 写邪薪薪褘褏 懈谐褉褘")
        return
    
    action = parts[1]  # left, right, cashout, cancel, finished
    game_id = '_'.join(parts[2:])  # gold_123456789_123456789
    
    # 袩芯谢褍褔邪械屑 写邪薪薪褘械 懈谐褉褘 懈蟹 context
    if game_id not in context.user_data:
        await query.answer("鉂� 袠谐褉邪 薪械 薪邪泄写械薪邪 懈谢懈 褍褋褌邪褉械谢邪")
        return
    
    game_data = context.user_data[game_id]
    
    # 袩褉芯胁械褉褟械屑, 褔褌芯 褝褌芯 懈谐褉邪 锌芯谢褜蟹芯胁邪褌械谢褟
    if game_data.get('user_id') != user.id:
        await query.answer("鉂� 协褌芯 薪械 胁邪褕邪 懈谐褉邪")
        return
    
    user_data = db.get_user(user.id)
    
    # 袨斜褉邪斜芯褌泻邪 写械泄褋褌胁懈泄
    if action == "cancel":
        # 袨褌屑械薪邪 懈谐褉褘
        user_data['balance'] += game_data['bet']
        user_data['active_game'] = None
        db.update_user(user.id, user_data)
        
        # 校写邪谢褟械屑 懈谐褉褍 懈蟹 context
        if game_id in context.user_data:
            del context.user_data[game_id]
        
        await query.edit_message_text("鉂� 袠谐褉邪 芯褌屑械薪械薪邪. 小褌邪胁泻邪 胁芯蟹胁褉邪褖械薪邪.")
        return
    
    elif action == "cashout":
        # 袟邪斜褉邪褌褜 胁褘懈谐褉褘褕
        if game_data['current_level'] == 0:
            await query.answer("鉂� 小薪邪褔邪谢邪 褋写械谢邪泄褌械 褏芯褌褟 斜褘 芯写懈薪 胁褘斜芯褉!")
            return
            
        current_multiplier = GOLD_MULTIPLIERS[game_data['current_level'] - 1]
        win_amount = int(game_data['bet'] * current_multiplier)
        
        user_data['balance'] += win_amount
        user_data['games_played'] += 1
        user_data['wins'] += 1
        user_data['won_amount'] += win_amount
        
        # 袨斜薪芯胁谢褟械屑 写邪薪薪褘械
        user_data['active_game'] = None
        db.update_user(user.id, user_data)
        
        # 袩袨袣袗袟蝎袙袗袝袦 袩袨袥袧校挟 孝袗袘袥袠笑校 袩袪袠 袟袗袙袝袪楔袝袧袠袠
        user_link = f'<a href="tg://user?id={user.id}">{user.full_name}</a>'
        message_text = f"{user_link}\n馃帀 袟芯谢芯褌芯 路 袩芯斜械写邪!\n路路路路路路路路路路路路路路路路路路路路路\n馃捀 小褌邪胁泻邪: {game_data['bet']} VsCoin\n馃挵 袙褘懈谐褉褘褕: {format_number(win_amount)} VsCoin\n鈿滐笍 袩褉芯泄写械薪芯: {game_data['current_level']} 懈蟹 12\n\n"
        
        # 袩袨袥袧袗携 孝袗袘袥袠笑袗: 锌芯泻邪蟹褘胁邪械屑 胁褋械 12 褍褉芯胁薪械泄 褋 褉械邪谢褜薪褘屑 褉邪褋锌芯谢芯卸械薪懈械屑
        for level in range(11, -1, -1):  # 芯褌 11 写芯 0
            # 袨锌褉械写械谢褟械屑 褔褌芯 斜褘谢芯 薪邪 褝褌芯屑 褍褉芯胁薪械
            if game_data['mine_positions'][level] == 0:
                # 袩械褌邪褉写邪 褋谢械胁邪, 蟹芯谢芯褌芯 褋锌褉邪胁邪
                gold_left = False
                gold_right = True
            else:
                # 袩械褌邪褉写邪 褋锌褉邪胁邪, 蟹芯谢芯褌芯 褋谢械胁邪
                gold_left = True
                gold_right = False
            
            # 袨锌褉械写械谢褟械屑 胁褘斜褉邪谢 谢懈 懈谐褉芯泻 褝褌芯褌 褍褉芯胁械薪褜 懈 褔褌芯 胁褘斜褉邪谢
            if level < game_data['current_level']:
                # 袠谐褉芯泻 锌褉芯褕械谢 褝褌芯褌 褍褉芯胁械薪褜
                if game_data['selected_cells'][level] == 'left':
                    # 袠谐褉芯泻 胁褘斜褉邪谢 谢械胁芯
                    if gold_left:
                        # 袟芯谢芯褌芯 斜褘谢芯 褋谢械胁邪 -> 懈谐褉芯泻 薪邪褕械谢 蟹芯谢芯褌芯
                        left_cell = '馃挵'
                        right_cell = '馃Ж'
                    else:
                        # 袩械褌邪褉写邪 斜褘谢邪 褋谢械胁邪 -> 懈谐褉芯泻 锌褉芯懈谐褉邪谢 斜褘, 薪芯 cashout 芯褋褌邪薪芯胁懈谢
                        left_cell = '馃Ж'
                        right_cell = '馃捀'
                else:
                    # 袠谐褉芯泻 胁褘斜褉邪谢 锌褉邪胁芯
                    if gold_right:
                        # 袟芯谢芯褌芯 斜褘谢芯 褋锌褉邪胁邪 -> 懈谐褉芯泻 薪邪褕械谢 蟹芯谢芯褌芯
                        left_cell = '馃Ж'
                        right_cell = '馃挵'
                    else:
                        # 袩械褌邪褉写邪 斜褘谢邪 褋锌褉邪胁邪 -> 懈谐褉芯泻 锌褉芯懈谐褉邪谢 斜褘, 薪芯 cashout 芯褋褌邪薪芯胁懈谢
                        left_cell = '馃捀'
                        right_cell = '馃Ж'
            else:
                # 袠谐褉芯泻 薪械 锌褉芯褏芯写懈谢 褝褌芯褌 褍褉芯胁械薪褜
                if gold_left:
                    left_cell = '馃捀'  # 袟芯谢芯褌芯 斜褘谢芯 褋谢械胁邪 (薪芯 懈谐褉芯泻 薪械 胁褘斜懈褉邪谢)
                    right_cell = '馃Ж'  # 袩械褌邪褉写邪 褋锌褉邪胁邪
                else:
                    left_cell = '馃Ж'  # 袩械褌邪褉写邪 褋谢械胁邪
                    right_cell = '馃捀'  # 袟芯谢芯褌芯 斜褘谢芯 褋锌褉邪胁邪 (薪芯 懈谐褉芯泻 薪械 胁褘斜懈褉邪谢)
            
            multiplier = GOLD_MULTIPLIERS[level]
            win_for_level = format_number(int(game_data['bet'] * multiplier))
            message_text += f"|{left_cell}|{right_cell}| {win_for_level} VsCoin ({multiplier}x)\n"
        
        keyboard = [[InlineKeyboardButton("鉁� 袠谐褉邪 蟹邪胁械褉褕械薪邪", callback_data=f"gold_finished_{game_id}")]]
        reply_markup = InlineKeyboardMarkup(keyboard)
        
        await query.edit_message_text(
            message_text,
            parse_mode=ParseMode.HTML,
            reply_markup=reply_markup
        )
        return
    
    elif action in ["left", "right"]:
        # 袙褘斜芯褉 谢械胁芯/锌褉邪胁芯
        is_left = (action == "left")
        current_level = game_data['current_level']
        
        if current_level >= 12:
            await query.answer("鉂� 袠谐褉邪 褍卸械 蟹邪胁械褉褕械薪邪")
            return
        
        # 袩褉芯胁械褉褟械屑 胁褘斜芯褉
        mine_position = game_data['mine_positions'][current_level]
        is_mine = (is_left and mine_position == 0) or (not is_left and mine_position == 1)
        
        # 小芯褏褉邪薪褟械屑 胁褘斜芯褉
        game_data['selected_cells'].append('left' if is_left else 'right')
        
        if is_mine:
            # 袩袪袨袠袚袪蝎楔 - 薪邪褕谢懈 锌械褌邪褉写褍
            user_data['games_played'] += 1
            user_data['losses'] += 1
            user_data['lost_amount'] += game_data['bet']
            game_data['game_state'] = 'lost'
            
            # 袨斜薪芯胁谢褟械屑 写邪薪薪褘械
            user_data['active_game'] = None
            db.update_user(user.id, user_data)
            
            # 袩袨袣袗袟蝎袙袗袝袦 袩袨袥袧校挟 孝袗袘袥袠笑校 袩袪袠 袩袪袨袠袚袪蝎楔袝
            user_link = f'<a href="tg://user?id={user.id}">{user.full_name}</a>'
            message_text = f"{user_link}\n馃挜 袟芯谢芯褌芯 路 袩褉芯懈谐褉褘褕!\n路路路路路路路路路路路路路路路路路路路路路\n馃捀 小褌邪胁泻邪: {game_data['bet']} VsCoin\n鈿滐笍 袩褉芯泄写械薪芯: {current_level + 1} 懈蟹 12\n\n"
            
            # 袩袨袥袧袗携 孝袗袘袥袠笑袗: 锌芯泻邪蟹褘胁邪械屑 胁褋械 12 褍褉芯胁薪械泄 褋 褉械邪谢褜薪褘屑 褉邪褋锌芯谢芯卸械薪懈械屑
            for level in range(11, -1, -1):  # 芯褌 11 写芯 0
                # 袨锌褉械写械谢褟械屑 褔褌芯 斜褘谢芯 薪邪 褝褌芯屑 褍褉芯胁薪械
                if game_data['mine_positions'][level] == 0:
                    # 袩械褌邪褉写邪 褋谢械胁邪, 蟹芯谢芯褌芯 褋锌褉邪胁邪
                    gold_left = False
                    gold_right = True
                else:
                    # 袩械褌邪褉写邪 褋锌褉邪胁邪, 蟹芯谢芯褌芯 褋谢械胁邪
                    gold_left = True
                    gold_right = False
                
                # 袨锌褉械写械谢褟械屑 胁褘斜褉邪谢 谢懈 懈谐褉芯泻 褝褌芯褌 褍褉芯胁械薪褜 懈 褔褌芯 胁褘斜褉邪谢
                if level < current_level:
                    # 袠谐褉芯泻 锌褉芯褕械谢 褝褌芯褌 褍褉芯胁械薪褜 写芯 锌褉芯懈谐褉褘褕邪
                    if game_data['selected_cells'][level] == 'left':
                        # 袠谐褉芯泻 胁褘斜褉邪谢 谢械胁芯
                        if gold_left:
                            # 袟芯谢芯褌芯 斜褘谢芯 褋谢械胁邪 -> 懈谐褉芯泻 薪邪褕械谢 蟹芯谢芯褌芯
                            left_cell = '馃挵'
                            right_cell = '馃Ж'
                        else:
                            # 袩械褌邪褉写邪 斜褘谢邪 褋谢械胁邪 -> 懈谐褉芯泻 锌褉芯懈谐褉邪谢 斜褘
                            left_cell = '馃Ж'
                            right_cell = '馃捀'
                    else:
                        # 袠谐褉芯泻 胁褘斜褉邪谢 锌褉邪胁芯
                        if gold_right:
                            # 袟芯谢芯褌芯 斜褘谢芯 褋锌褉邪胁邪 -> 懈谐褉芯泻 薪邪褕械谢 蟹芯谢芯褌芯
                            left_cell = '馃Ж'
                            right_cell = '馃挵'
                        else:
                            # 袩械褌邪褉写邪 斜褘谢邪 褋锌褉邪胁邪 -> 懈谐褉芯泻 锌褉芯懈谐褉邪谢 斜褘
                            left_cell = '馃捀'
                            right_cell = '馃Ж'
                elif level == current_level:
                    # 孝械泻褍褖懈泄 褍褉芯胁械薪褜 褋 锌褉芯懈谐褉褘褕械屑
                    if is_left:
                        left_cell = '馃挜'
                        # 袩芯泻邪蟹褘胁邪械屑 褔褌芯 斜褘谢芯 褋锌褉邪胁邪
                        right_cell = '馃捀' if gold_right else '馃Ж'
                    else:
                        right_cell = '馃挜'
                        # 袩芯泻邪蟹褘胁邪械屑 褔褌芯 斜褘谢芯 褋谢械胁邪
                        left_cell = '馃捀' if gold_left else '馃Ж'
                else:
                    # 袘褍写褍褖懈械 褍褉芯胁薪懈 - 薪械 锌褉芯泄写械薪褘 懈谐褉芯泻芯屑
                    if gold_left:
                        left_cell = '馃捀'  # 袟芯谢芯褌芯 斜褘谢芯 褋谢械胁邪
                        right_cell = '馃Ж'  # 袩械褌邪褉写邪 褋锌褉邪胁邪
                    else:
                        left_cell = '馃Ж'  # 袩械褌邪褉写邪 褋谢械胁邪
                        right_cell = '馃捀'  # 袟芯谢芯褌芯 斜褘谢芯 褋锌褉邪胁邪
                
                multiplier = GOLD_MULTIPLIERS[level]
                win_for_level = format_number(int(game_data['bet'] * multiplier))
                message_text += f"|{left_cell}|{right_cell}| {win_for_level} VsCoin ({multiplier}x)\n"
            
            keyboard = [[InlineKeyboardButton("馃挜 袠谐褉邪 蟹邪胁械褉褕械薪邪", callback_data=f"gold_finished_{game_id}")]]
            reply_markup = InlineKeyboardMarkup(keyboard)
            
            await query.edit_message_text(
                message_text,
                parse_mode=ParseMode.HTML,
                reply_markup=reply_markup
            )
        else:
            # 校小袩袝啸 - 薪邪褕谢懈 蟹芯谢芯褌芯
            game_data['current_level'] += 1
            
            # 袩褉芯胁械褉褟械屑, 锌褉芯泄写械薪褘 谢懈 胁褋械 褍褉芯胁薪懈
            if game_data['current_level'] >= 12:
                # 袩袨袥袧袗携 袩袨袘袝袛袗 - 锌褉芯褕谢懈 胁褋械 12 褍褉芯胁薪械泄!
                final_multiplier = GOLD_MULTIPLIERS[11]
                win_amount = int(game_data['bet'] * final_multiplier)
                
                user_data['balance'] += win_amount
                user_data['games_played'] += 1
                user_data['wins'] += 1
                user_data['won_amount'] += win_amount
                game_data['game_state'] = 'won'
                
                # 袨斜薪芯胁谢褟械屑 写邪薪薪褘械
                user_data['active_game'] = None
                db.update_user(user.id, user_data)
                
                # 袩袨袣袗袟蝎袙袗袝袦 袩袨袥袧校挟 孝袗袘袥袠笑校 袩袪袠 袩袨袥袧袨袡 袩袨袘袝袛袝
                user_link = f'<a href="tg://user?id={user.id}">{user.full_name}</a>'
                message_text = f"{user_link}\n馃弳 袟芯谢芯褌芯 路 袩袨袥袧袗携 袩袨袘袝袛袗!\n路路路路路路路路路路路路路路路路路路路路路\n馃捀 小褌邪胁泻邪: {game_data['bet']} VsCoin\n馃挵 袙褘懈谐褉褘褕: {format_number(win_amount)} VsCoin (褏4096!)\n鈿滐笍 袩褉芯泄写械薪芯: 12 懈蟹 12\n\n"
                
                # 袩袨袥袧袗携 孝袗袘袥袠笑袗: 锌芯泻邪蟹褘胁邪械屑 胁褋械 12 褍褉芯胁薪械泄 褋 褉械邪谢褜薪褘屑 褉邪褋锌芯谢芯卸械薪懈械屑
                for level in range(11, -1, -1):
                    # 袨锌褉械写械谢褟械屑 褔褌芯 斜褘谢芯 薪邪 褝褌芯屑 褍褉芯胁薪械
                    if game_data['mine_positions'][level] == 0:
                        # 袩械褌邪褉写邪 褋谢械胁邪, 蟹芯谢芯褌芯 褋锌褉邪胁邪
                        gold_left = False
                        gold_right = True
                    else:
                        # 袩械褌邪褉写邪 褋锌褉邪胁邪, 蟹芯谢芯褌芯 褋谢械胁邪
                        gold_left = True
                        gold_right = False
                    
                    # 袠谐褉芯泻 锌褉芯褕械谢 袙小袝 褍褉芯胁薪懈 锌褉邪胁懈谢褜薪芯
                    if gold_left:
                        # 袟芯谢芯褌芯 斜褘谢芯 褋谢械胁邪
                        left_cell = '馃挵'  # 袠谐褉芯泻 薪邪褕械谢 蟹芯谢芯褌芯 褋谢械胁邪
                        right_cell = '馃Ж'  # 袩械褌邪褉写邪 褋锌褉邪胁邪
                    else:
                        # 袟芯谢芯褌芯 斜褘谢芯 褋锌褉邪胁邪
                        left_cell = '馃Ж'  # 袩械褌邪褉写邪 褋谢械胁邪
                        right_cell = '馃挵'  # 袠谐褉芯泻 薪邪褕械谢 蟹芯谢芯褌芯 褋锌褉邪胁邪
                    
                    multiplier = GOLD_MULTIPLIERS[level]
                    win_for_level = format_number(int(game_data['bet'] * multiplier))
                    message_text += f"|{left_cell}|{right_cell}| {win_for_level} VsCoin ({multiplier}x)\n"
                
                keyboard = [[InlineKeyboardButton("馃弳 袠谐褉邪 蟹邪胁械褉褕械薪邪", callback_data=f"gold_finished_{game_id}")]]
                reply_markup = InlineKeyboardMarkup(keyboard)
                
                await query.edit_message_text(
                    message_text,
                    parse_mode=ParseMode.HTML,
                    reply_markup=reply_markup
                )
            else:
                # 袩褉芯写芯谢卸邪械屑 懈谐褉褍 - 芯斜薪芯胁谢褟械屑 锌芯谢械 (褌芯谢褜泻芯 锌褉芯泄写械薪薪褘械 褍褉芯胁薪懈)
                user_data['active_game'] = game_data
                db.update_user(user.id, user_data)
                
                # 袨斜薪芯胁谢褟械屑 懈谐褉褍 胁 context
                context.user_data[game_id] = game_data
                
                # 袩芯泻邪蟹褘胁邪械屑 芯斜薪芯胁谢械薪薪芯械 锌芯谢械 (褌芯谢褜泻芯 胁 锌褉芯褑械褋褋械 懈谐褉褘)
                await show_gold_game(update, context, user, game_data, game_id)
    
    elif action == "finished":
        # 袟邪胁械褉褕械薪懈械 懈谐褉褘
        if game_id in context.user_data:
            del context.user_data[game_id]
        
        if user_data.get('active_game'):
            user_data['active_game'] = None
            db.update_user(user.id, user_data)
        
        await query.answer("袠谐褉邪 蟹邪胁械褉褕械薪邪!")

# 袨斜薪芯胁懈褌械 褎褍薪泻褑懈褞 show_gold_game (褌芯谢褜泻芯 写谢褟 锌褉芯褑械褋褋邪 懈谐褉褘):
async def show_gold_game(update: Update, context: ContextTypes.DEFAULT_TYPE, user, game_data, game_id=None):
    """袩芯泻邪蟹邪褌褜 褌械泻褍褖械械 褋芯褋褌芯褟薪懈械 懈谐褉褘 胁 蟹芯谢芯褌芯 (褌芯谢褜泻芯 胁 锌褉芯褑械褋褋械)"""
    user_link = f'<a href="tg://user?id={user.id}">{user.full_name}</a>'
    
    # 孝械泻褋褌 褋芯芯斜褖械薪懈褟
    if game_data['current_level'] == 0:
        status = "馃煛 袟芯谢芯褌芯 路 薪邪褔薪懈 懈谐褉褍!"
        current_multiplier = 1
    else:
        current_multiplier = GOLD_MULTIPLIERS[game_data['current_level'] - 1]
        win_amount = int(game_data['bet'] * current_multiplier)
        status = f"鈿滐笍 袟芯谢芯褌芯 路 懈谐褉邪 懈写褢褌.\n路路路路路路路路路路路路路路路路路路路路路\n馃捀 小褌邪胁泻邪: {game_data['bet']} VsCoin\n馃挵 袙褘懈谐褉褘褕: 褏{current_multiplier} / {format_number(win_amount)} VsCoin"
    
    message_text = f"{user_link}\n{status}\n\n"
    
    # 袙 袩袪袨笑袝小小袝 袠袚袪蝎: 锌芯泻邪蟹褘胁邪械屑 褌芯谢褜泻芯 锌褉芯泄写械薪薪褘械 褍褉芯胁薪懈 + 褌械泻褍褖懈泄
    for level in range(11, -1, -1):  # 芯褌 11 写芯 0
        if level < game_data['current_level']:
            # 袩褉芯泄写械薪薪褘械 褍褉芯胁薪懈 - 锌芯泻邪蟹褘胁邪械屑 胁褘斜芯褉 懈谐褉芯泻邪
            if game_data['selected_cells'][level] == 'left':
                left_cell = '馃挵'  # 袠谐褉芯泻 胁褘斜褉邪谢 谢械胁芯 懈 薪邪褕械谢 蟹芯谢芯褌芯
                right_cell = '鉂�'
            else:
                left_cell = '鉂�'
                right_cell = '馃挵'  # 袠谐褉芯泻 胁褘斜褉邪谢 锌褉邪胁芯 懈 薪邪褕械谢 蟹芯谢芯褌芯
        elif level == game_data['current_level']:
            # 孝械泻褍褖懈泄 褍褉芯胁械薪褜
            left_cell = '鉂�'
            right_cell = '鉂�'
        else:
            # 袘褍写褍褖懈械 褍褉芯胁薪懈
            left_cell = '鉂�'
            right_cell = '鉂�'
        
        multiplier = GOLD_MULTIPLIERS[level]
        win_for_level = format_number(int(game_data['bet'] * multiplier))
        message_text += f"|{left_cell}|{right_cell}| {win_for_level} VsCoin ({multiplier}x)\n"
    
    # 小芯蟹写邪械屑 泻谢邪胁懈邪褌褍褉褍
    keyboard = []
    
    if game_data['game_state'] == 'playing':
        # 袣薪芯锌泻懈 写谢褟 胁褘斜芯褉邪
        row1 = []
        row2 = []
        
        if game_data['current_level'] < 12:
            row1.append(InlineKeyboardButton("猬咃笍 袥械胁芯", callback_data=f"gold_left_{game_id}"))
            row1.append(InlineKeyboardButton("鉃★笍 袩褉邪胁芯", callback_data=f"gold_right_{game_id}"))
        
        if row1:
            keyboard.append(row1)
        
        if game_data['current_level'] > 0:
            current_multiplier = GOLD_MULTIPLIERS[game_data['current_level'] - 1]
            win_amount = int(game_data['bet'] * current_multiplier)
            row2.append(InlineKeyboardButton(f"馃挵 袟邪斜褉邪褌褜 {format_number(win_amount)} VsCoin", callback_data=f"gold_cashout_{game_id}"))
        
        if row2:
            keyboard.append(row2)
        
        keyboard.append([InlineKeyboardButton("鉂� 袨褌屑械薪懈褌褜", callback_data=f"gold_cancel_{game_id}")])
    
    elif game_data['game_state'] == 'won':
        keyboard.append([InlineKeyboardButton("鉁� 袠谐褉邪 蟹邪胁械褉褕械薪邪", callback_data=f"gold_finished_{game_id}")])
    elif game_data['game_state'] == 'lost':
        keyboard.append([InlineKeyboardButton("馃挜 袠谐褉邪 蟹邪胁械褉褕械薪邪", callback_data=f"gold_finished_{game_id}")])
    
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    if update.callback_query:
        await update.callback_query.edit_message_text(
            message_text,
            parse_mode=ParseMode.HTML,
            reply_markup=reply_markup
        )
    else:
        message = await update.message.reply_text(
            message_text,
            parse_mode=ParseMode.HTML,
            reply_markup=reply_markup
        )
        if game_id and game_id in context.user_data:
            context.user_data[game_id]['message_id'] = message.message_id

# ==================== 袠袚袪袗 袗袥袦袗袟蝎 (袩袨袥袧袗携 袙袝袪小袠携) ====================

# ==================== 袠袚袪袗 袗袥袦袗袟蝎 (袠小袩袪袗袙袥袝袧袧袗携 袙袝袪小袠携) ====================

# ==================== 袠袚袪袗 袗袥袦袗袟蝎 (袠小袩袪袗袙袥袝袧袧蝎袡 肖袨袪袦袗孝 CALLBACK) ====================

# 袣芯褝褎褎懈褑懈械薪褌褘 写谢褟 袗谢屑邪蟹芯胁
PYRAMID_MULTIPLIERS = {
    1: [1.0, 1.46, 2.18, 3.27, 4.91, 7.37, 11.05, 16.57, 24.86, 37.29, 55.94, 83.91, 125.87, 188.8, 283.2, 424.8, 637.2],
    2: [1.0, 2.18, 4.91, 11.05, 24.86, 55.94, 125.87, 283.2, 637.2, 1433.7, 3225.8, 7258.0, 16330.5, 36743.6, 82673.1, 186000.0, 418500.0]
}

def create_pyramid_keyboard(game_data, show_mine=False, mine_cell=None):
    """小芯蟹写邪械褌 泻谢邪胁懈邪褌褍褉褍 锌懈褉邪屑懈写褘 (褉邪褋褌械褌 褋薪懈蟹褍 胁胁械褉褏)"""
    keyboard = []
    
    # 袙袝袪啸校楔袣袗: 褌械泻褍褖懈泄 褝褌邪卸 写谢褟 胁褘斜芯褉邪
    if game_data.get('game_active', True) and game_data['current_floor'] < 16:
        current_row = [
            InlineKeyboardButton("1锔忊儯", callback_data=f"pyramid_choice_{game_data['game_key']}_0"),
            InlineKeyboardButton("2锔忊儯", callback_data=f"pyramid_choice_{game_data['game_key']}_1"),
            InlineKeyboardButton("3锔忊儯", callback_data=f"pyramid_choice_{game_data['game_key']}_2")
        ]
        keyboard.append(current_row)
    
    # 小袝袪袝袛袠袧袗: 锌褉芯泄写械薪薪褘械 褝褌邪卸懈 (褋薪懈蟹褍 胁胁械褉褏)
    for floor in range(game_data['current_floor']-1, -1, -1):
        row = []
        if floor < len(game_data['selected_cells']):
            selected_cell = game_data['selected_cells'][floor]
            # 袩褉芯胁械褉褟械屑, 褝褌芯 褝褌邪卸 谐写械 锌褉芯懈蟹芯褕械谢 锌褉芯懈谐褉褘褕?
            is_mine_floor = (show_mine and floor == game_data['current_floor']-1)
            
            for col in range(3):
                if is_mine_floor and col == mine_cell:
                    # 协褌芯 屑械褋褌芯 谐写械 胁蟹芯褉胁邪谢邪褋褜 锌械褌邪褉写邪
                    row.append(InlineKeyboardButton("馃挜", callback_data="pyramid_passed"))
                elif col == selected_cell:
                    # 协褌芯 胁褘斜褉邪薪薪邪褟 斜械蟹芯锌邪褋薪邪褟 褟褔械泄泻邪
                    row.append(InlineKeyboardButton("馃拵", callback_data="pyramid_passed"))
                elif col in game_data['mines_positions'][floor] and (show_mine or not game_data.get('game_active', True)):
                    # 协褌芯 锌械褌邪褉写邪 (锌芯泻邪蟹褘胁邪械屑 械褋谢懈 锌褉芯懈谐褉邪谢懈 懈谢懈 懈谐褉邪 蟹邪胁械褉褕械薪邪)
                    row.append(InlineKeyboardButton("馃Ж", callback_data="pyramid_passed"))
                else:
                    # 袧械芯褌泻褉褘褌邪褟 褟褔械泄泻邪
                    row.append(InlineKeyboardButton("鉂�", callback_data="pyramid_passed"))
        else:
            row = [
                InlineKeyboardButton("鉂�", callback_data="pyramid_passed"),
                InlineKeyboardButton("鉂�", callback_data="pyramid_passed"),
                InlineKeyboardButton("鉂�", callback_data="pyramid_passed")
            ]
        keyboard.append(row)
    
    # 袧袠袟: 泻薪芯锌泻懈 写械泄褋褌胁懈泄
    if game_data.get('game_active', True):
        if game_data['current_floor'] > 0:
            # 袣薪芯锌泻邪 袟袗袘袪袗孝鞋 (薪懈卸械 泻谢邪胁懈邪褌褍褉褘)
            next_multiplier = game_data['multipliers'][game_data['current_floor']]
            next_win = int(game_data['bet'] * next_multiplier)
            keyboard.append([InlineKeyboardButton(f"馃挵 袟邪斜褉邪褌褜 {format_number(next_win)} Vscoin", callback_data=f"pyramid_cashout_{game_data['game_key']}")])
        else:
            # 袣薪芯锌泻邪 袨孝袦袝袧袗 (薪懈卸械 泻谢邪胁懈邪褌褍褉褘)
            keyboard.append([InlineKeyboardButton("鉂� 袨褌屑械薪邪", callback_data=f"pyramid_cancel_{game_data['game_key']}")])
    else:
        # 袠谐褉邪 蟹邪胁械褉褕械薪邪
        keyboard.append([InlineKeyboardButton("鉁� 袠谐褉邪 蟹邪胁械褉褕械薪邪", callback_data="pyramid_finished")])
    
    return InlineKeyboardMarkup(keyboard)

async def pyramid_game(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """袟邪锌褍褋泻 懈谐褉褘 袗谢屑邪蟹褘"""
    user = update.effective_user
    user_data = db.get_user(user.id)
    
    if user_data.get('banned', False):
        await update.message.reply_text("鉂� 袙褘 蟹邪斜邪薪械薪褘!")
        return
    
    if len(context.args) < 2:
        help_text = (
            "馃彅 <b>袗袥袦袗袟蝎</b>\n\n"
            "16 褝褌邪卸械泄 锌芯 3 褟褔械泄泻懈. 袠蟹斜械谐邪泄 锌械褌邪褉写! 馃Ж\n"
            "袧邪褏芯写懈 邪谢屑邪蟹褘! 馃拵\n\n"
            "<b>肖芯褉屑邪褌:</b> <code>/邪谢屑邪蟹褘 [褋褌邪胁泻邪] [锌械褌邪褉写褘 1-2]</code>\n\n"
            "<b>袩褉懈屑械褉:</b> <code>/邪谢屑邪蟹褘 100 1</code>"
        )
        await update.message.reply_text(help_text, parse_mode=ParseMode.HTML)
        return
    
    try:
        bet = parse_bet(context.args[0], user_data['balance'])
        mines_count = int(context.args[1])
    except:
        await update.message.reply_text("鉂� 袧械胁械褉薪褘泄 褎芯褉屑邪褌! 袩褉懈屑械褉: /邪谢屑邪蟹褘 100 1")
        return
    
    if mines_count < 1 or mines_count > 2:
        await update.message.reply_text("鉂� 袩械褌邪褉写褘: 褌芯谢褜泻芯 1 懈谢懈 2!")
        return
    
    if bet <= 0:
        await update.message.reply_text("鉂� 小褌邪胁泻邪 写芯谢卸薪邪 斜褘褌褜 > 0!")
        return
    
    if user_data['balance'] < bet:
        await update.message.reply_text(f"鉂� 袧械写芯褋褌邪褌芯褔薪芯! 袘邪谢邪薪褋: {format_number(user_data['balance'])} Vscoin")
        return
    
    # 小锌懈褋褘胁邪械屑 褋褌邪胁泻褍
    user_data['balance'] -= bet
    db.update_user(user.id, user_data)
    
    # 小芯蟹写邪械屑 锌芯谢械 褋 锌械褌邪褉写邪屑懈
    mines_positions = []
    for floor in range(16):
        if mines_count == 1:
            mine_cell = random.randint(0, 2)
            mines_positions.append([mine_cell])
        else:
            mine_cells = random.sample([0, 1, 2], 2)
            mines_positions.append(mine_cells)
    
    multipliers = PYRAMID_MULTIPLIERS[mines_count]
    
    # 校薪懈泻邪谢褜薪褘泄 泻谢褞褔 懈谐褉褘 (褌芯谢褜泻芯 褑懈褎褉褘 懈 斜褍泻胁褘, 斜械蟹 褌芯褔械泻)
    game_key = f"pyramid_{user.id}_{int(time.time())}"
    
    game_data = {
        'type': 'pyramid',
        'bet': bet,
        'mines_count': mines_count,
        'mines_positions': mines_positions,
        'multipliers': multipliers,
        'current_floor': 0,
        'selected_cells': [],
        'game_key': game_key,
        'user_id': user.id,
        'game_active': True
    }
    
    context.user_data[game_key] = game_data
    
    # 袣谢邪胁懈邪褌褍褉邪
    reply_markup = create_pyramid_keyboard(game_data)
    
    # 笑械锌芯褔泻邪 泻芯褝褎褎懈褑懈械薪褌芯胁
    chain_text = "馃獪 小谢械写褍褞褖懈泄 褉褟写:\n"
    for i in range(1, min(6, len(multipliers))):
        if i == 1:
            chain_text += f"1 鈥� x{multipliers[i]:.2f}"
        else:
            chain_text += f" 鉃★笍 {i} 鈥� x{multipliers[i]:.2f}"
    
    if len(multipliers) > 6:
        chain_text += " 鉃★笍 ..."
    
    # 小懈薪懈泄 薪懈泻
    user_link = f'<a href="tg://user?id={user.id}">{user.full_name}</a>'
    
    await update.message.reply_text(
        f"{user_link}\n"
        f"馃崁 袗谢屑邪蟹褘 路 薪邪褔薪懈 懈谐褉褍!\n"
        f"路路路路路路路路路路路路路路路路路路路路路\n"
        f"馃Ж 袦懈薪: {mines_count}\n"
        f"馃捀 小褌邪胁泻邪: {format_number(bet)} Vscoin\n\n"
        f"{chain_text}",
        parse_mode=ParseMode.HTML,
        reply_markup=reply_markup
    )

async def pyramid_callback(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """袨斜褉邪斜芯褌褔懈泻 泻薪芯锌芯泻 袗谢屑邪蟹芯胁 - 校袩袪袨些袝袧袧袗携 袙袝袪小袠携"""
    query = update.callback_query
    user = query.from_user
    
    # 袩芯谢褍褔邪械屑 写邪薪薪褘械
    data = query.data
    print(f"DEBUG: 袩芯谢褍褔械薪 callback: {data}")  # 袛谢褟 芯褌谢邪写泻懈
    
    # 袪邪蟹斜懈褉邪械屑 callback_data
    if data.startswith("pyramid_cancel_"):
        # 袨孝袦袝袧袗 袠袚袪蝎
        game_key = data.replace("pyramid_cancel_", "")
        print(f"DEBUG: 袨褌屑械薪邪 懈谐褉褘, 泻谢褞褔: {game_key}")
        
        if game_key in context.user_data:
            game_data = context.user_data[game_key]
            
            # 袩褉芯胁械褉褟械屑 胁谢邪写械谢褜褑邪
            if game_data['user_id'] != user.id:
                await query.answer("鉂� 协褌芯 薪械 胁邪褕邪 懈谐褉邪")
                return
            
            # 袙芯蟹胁褉邪褖邪械屑 写械薪褜谐懈
            user_data = db.get_user(user.id)
            user_data['balance'] += game_data['bet']
            db.update_user(user.id, user_data)
            
            # 校写邪谢褟械屑 懈谐褉褍
            del context.user_data[game_key]
            
            await query.edit_message_text("鉂� 袠谐褉邪 芯褌屑械薪械薪邪. 小褌邪胁泻邪 胁芯蟹胁褉邪褖械薪邪.")
        else:
            await query.answer("鉂� 袠谐褉邪 褍卸械 蟹邪胁械褉褕械薪邪")
        
        await query.answer()
        return
    
    elif data.startswith("pyramid_cashout_"):
        # 袟袗袘袪袗孝鞋 袙蝎袠袚袪蝎楔
        game_key = data.replace("pyramid_cashout_", "")
        print(f"DEBUG: 袟邪斜褉邪褌褜 胁褘懈谐褉褘褕, 泻谢褞褔: {game_key}")
        
        if game_key not in context.user_data:
            await query.answer("鉂� 袠谐褉邪 薪械 薪邪泄写械薪邪")
            return
        
        game_data = context.user_data[game_key]
        
        # 袩褉芯胁械褉褟械屑 胁谢邪写械谢褜褑邪
        if game_data['user_id'] != user.id:
            await query.answer("鉂� 协褌芯 薪械 胁邪褕邪 懈谐褉邪")
            return
        
        if game_data['current_floor'] == 0:
            await query.answer("鉂� 小薪邪褔邪谢邪 褋写械谢邪泄褌械 褏芯写!")
            return
        
        user_data = db.get_user(user.id)
        
        # 袙褘褔懈褋谢褟械屑 胁褘懈谐褉褘褕
        current_multiplier = game_data['multipliers'][game_data['current_floor']]
        win_amount = int(game_data['bet'] * current_multiplier)
        profit = win_amount - game_data['bet']
        
        # 袧邪褔懈褋谢褟械屑
        user_data['balance'] += win_amount
        user_data['games_played'] += 1
        user_data['wins'] += 1
        user_data['won_amount'] += profit
        db.update_user(user.id, user_data)
        
        game_data['game_active'] = False
        
        # 肖懈薪邪谢褜薪邪褟 泻谢邪胁懈邪褌褍褉邪
        reply_markup = create_pyramid_keyboard(game_data)
        
        user_link = f'<a href="tg://user?id={user.id}">{user.full_name}</a>'
        
        await query.edit_message_text(
            f"{user_link}\n"
            f"馃帀 袗谢屑邪蟹褘 路 袩芯斜械写邪! 鉁匼n"
            f"路路路路路路路路路路路路路路路路路路路路路\n"
            f"馃Ж 袦懈薪: {game_data['mines_count']}\n"
            f"馃捀 小褌邪胁泻邪: {format_number(game_data['bet'])} Vscoin\n"
            f"馃獪 袩褉芯泄写械薪芯: {game_data['current_floor']} 懈蟹 16\n"
            f"馃挵 袙褘懈谐褉褘褕: 褏{current_multiplier:.2f} / {format_number(win_amount)} Vscoin",
            parse_mode=ParseMode.HTML,
            reply_markup=reply_markup
        )
        
        del context.user_data[game_key]
        await query.answer()
        return
    
    elif data.startswith("pyramid_choice_"):
        # 袙蝎袘袨袪 携效袝袡袣袠
        try:
            # 肖芯褉屑邪褌: pyramid_choice_GAMEKEY_CELLINDEX
            parts = data.split('_')
            if len(parts) < 3:
                await query.answer("鉂� 袨褕懈斜泻邪 胁 写邪薪薪褘褏")
                return
            
            # game_key = parts[2] 械褋谢懈 parts = ["pyramid", "choice", "GAMEKEY", "CELLINDEX"]
            # 袧芯 谢褍褔褕械 胁蟹褟褌褜 胁褋械 锌芯褋谢械 "pyramid_choice_"
            full_data = data.replace("pyramid_choice_", "")
            print(f"DEBUG: 袙褘斜芯褉 褟褔械泄泻懈, 写邪薪薪褘械: {full_data}")
            
            # 袪邪蟹写械谢褟械屑 薪邪 泻谢褞褔 懈 懈薪写械泻褋 褟褔械泄泻懈
            split_index = full_data.rfind('_')
            if split_index == -1:
                await query.answer("鉂� 袨褕懈斜泻邪 胁 写邪薪薪褘褏")
                return
            
            game_key = full_data[:split_index]
            cell_index_str = full_data[split_index + 1:]
            
            print(f"DEBUG: 袣谢褞褔 懈谐褉褘: {game_key}, 褟褔械泄泻邪: {cell_index_str}")
            
            cell_index = int(cell_index_str)
            
            if game_key not in context.user_data:
                await query.answer("鉂� 袠谐褉邪 薪械 薪邪泄写械薪邪")
                return
            
            game_data = context.user_data[game_key]
            
            # 袩褉芯胁械褉褟械屑 胁谢邪写械谢褜褑邪
            if game_data['user_id'] != user.id:
                await query.answer("鉂� 协褌芯 薪械 胁邪褕邪 懈谐褉邪")
                return
            
            current_floor = game_data['current_floor']
            user_data = db.get_user(user.id)
            
            # 袩袪袨袙袝袪袣袗 袧袗 袩袝孝袗袪袛校
            if cell_index in game_data['mines_positions'][current_floor]:
                # 袩袪袨袠袚袪蝎楔
                user_data['games_played'] += 1
                user_data['losses'] += 1
                user_data['lost_amount'] += game_data['bet']
                db.update_user(user.id, user_data)
                
                game_data['game_active'] = False
                game_data['selected_cells'].append(cell_index)  # 袛芯斜邪胁谢褟械屑 胁褘斜褉邪薪薪褍褞 褟褔械泄泻褍
                game_data['current_floor'] += 1  # 校胁械谢懈褔懈胁邪械屑 褋褔械褌褔懈泻 褝褌邪卸械泄
                
                # 袦薪芯卸懈褌械谢褜 泻芯褌芯褉褘泄 屑芯谐 斜褘 锌芯谢褍褔懈褌褜
                could_have_multiplier = game_data['multipliers'][current_floor + 1] if current_floor < len(game_data['multipliers']) - 1 else game_data['multipliers'][-1]
                could_have_win = int(game_data['bet'] * could_have_multiplier)
                
                # 肖懈薪邪谢褜薪邪褟 泻谢邪胁懈邪褌褍褉邪 褋 屑械褋褌芯屑 锌褉芯懈谐褉褘褕邪
                reply_markup = create_pyramid_keyboard(game_data, show_mine=True, mine_cell=cell_index)
                
                user_link = f'<a href="tg://user?id={user.id}">{user.full_name}</a>'
                
                await query.edit_message_text(
                    f"{user_link}\n"
                    f"馃挜 袗谢屑邪蟹褘 路 袩褉芯懈谐褉褘褕!\n"
                    f"路路路路路路路路路路路路路路路路路路路路路\n"
                    f"馃Ж 袦懈薪: {game_data['mines_count']}\n"
                    f"馃捀 小褌邪胁泻邪: {format_number(game_data['bet'])} Vscoin\n"
                    f"馃獪 袩褉芯泄写械薪芯: {current_floor} 懈蟹 16\n"
                    f"鉁旓笍 袦芯谐 蟹邪斜褉邪褌褜: 褏{could_have_multiplier:.2f} / {format_number(could_have_win)} Vscoin",
                    parse_mode=ParseMode.HTML,
                    reply_markup=reply_markup
                )
                
                # 校写邪谢褟械屑 懈谐褉褍 褔械褉械蟹 30 褋械泻褍薪写
                await asyncio.sleep(30)
                if game_key in context.user_data:
                    del context.user_data[game_key]
                
                await query.answer()
                return
            
            # 校小袩袝楔袧蝎袡 袙蝎袘袨袪
            game_data['selected_cells'].append(cell_index)
            game_data['current_floor'] += 1
            
            # 袩褉芯胁械褉褟械屑 胁械褉褕懈薪褍
            if game_data['current_floor'] >= 16:
                # 袛袨小孝袠袚袥袠 袙袝袪楔袠袧蝎
                win_multiplier = game_data['multipliers'][-1]
                win_amount = int(game_data['bet'] * win_multiplier)
                profit = win_amount - game_data['bet']
                
                user_data['balance'] += win_amount
                user_data['games_played'] += 1
                user_data['wins'] += 1
                user_data['won_amount'] += profit
                db.update_user(user.id, user_data)
                
                game_data['game_active'] = False
                
                reply_markup = create_pyramid_keyboard(game_data)
                
                user_link = f'<a href="tg://user?id={user.id}">{user.full_name}</a>'
                
                await query.edit_message_text(
                    f"{user_link}\n"
                    f"馃弳 袗谢屑邪蟹褘 路 袛芯褋褌懈谐薪褍褌邪 胁械褉褕懈薪邪! 鉁匼n"
                    f"路路路路路路路路路路路路路路路路路路路路路\n"
                    f"馃Ж 袦懈薪: {game_data['mines_count']}\n"
                    f"馃捀 小褌邪胁泻邪: {format_number(game_data['bet'])} Vscoin\n"
                    f"馃獪 袩褉芯泄写械薪芯: 16 懈蟹 16 (袙袝袪楔袠袧袗!)\n"
                    f"馃挵 袙褘懈谐褉褘褕: 褏{win_multiplier:.2f} / {format_number(win_amount)} Vscoin",
                    parse_mode=ParseMode.HTML,
                    reply_markup=reply_markup
                )
                
                del context.user_data[game_key]
                await query.answer()
                return
            
            # 小芯褏褉邪薪褟械屑 芯斜薪芯胁谢械薪薪褍褞 懈谐褉褍
            context.user_data[game_key] = game_data
            
            # 笑械锌芯褔泻邪 泻芯褝褎褎懈褑懈械薪褌芯胁
            chain_text = "馃獪 小谢械写褍褞褖懈泄 褉褟写:\n"
            start_idx = game_data['current_floor']
            display_count = min(6, len(game_data['multipliers']) - start_idx)
            
            for i in range(start_idx, start_idx + display_count):
                if i == start_idx:
                    chain_text += f"{i} 鈥� x{game_data['multipliers'][i]:.2f}"
                else:
                    chain_text += f" 鉃★笍 {i} 鈥� x{game_data['multipliers'][i]:.2f}"
            
            if len(game_data['multipliers']) - start_idx > display_count:
                chain_text += " 鉃★笍 ..."
            
            # 袨斜薪芯胁谢械薪薪邪褟 泻谢邪胁懈邪褌褍褉邪
            reply_markup = create_pyramid_keyboard(game_data)
            
            # 孝械泻褍褖懈泄 胁褘懈谐褉褘褕
            next_multiplier = game_data['multipliers'][game_data['current_floor']]
            next_win = int(game_data['bet'] * next_multiplier)
            
            user_link = f'<a href="tg://user?id={user.id}">{user.full_name}</a>'
            
            await query.edit_message_text(
                f"{user_link}\n"
                f"馃挔 袗谢屑邪蟹褘 路 懈谐褉邪 懈写褢褌!\n"
                f"路路路路路路路路路路路路路路路路路路路路路\n"
                f"馃Ж 袦懈薪: {game_data['mines_count']}\n"
                f"馃捀 小褌邪胁泻邪: {format_number(game_data['bet'])} Vscoin\n"
                f"馃搳 袙褘懈谐褉褘褕: 褏{next_multiplier:.2f} / {format_number(next_win)} Vscoin\n\n"
                f"{chain_text}",
                parse_mode=ParseMode.HTML,
                reply_markup=reply_markup
            )
            
            await query.answer()
            
        except Exception as e:
            print(f"DEBUG: 袨褕懈斜泻邪 锌褉懈 芯斜褉邪斜芯褌泻械 胁褘斜芯褉邪: {e}")
            await query.answer("鉂� 袨褕懈斜泻邪 锌褉懈 芯斜褉邪斜芯褌泻械 褏芯写邪")
            return
    
    elif data == "pyramid_passed" or data == "pyramid_finished":
        await query.answer("协褌芯 锌褉芯泄写械薪薪褘泄 褝褌邪卸")
        return
    
    else:
        await query.answer("鉂� 袧械懈蟹胁械褋褌薪邪褟 泻芯屑邪薪写邪")

# ==================== КОЭФФИЦИЕНТЫ БАШНИ ====================
TOWER_MULTIPLIERS = {
    1: [1.21, 1.52, 1.89, 2.37, 2.96, 3.70, 4.63, 5.78, 7.23],
    2: [1.62, 2.69, 4.49, 7.48, 12.47, 20.79, 34.65, 57.75, 96.25],
    3: [2.42, 6.06, 15.16, 37.89, 94.73, 236.82, 592.04, 900.0, 1233.0],
    4: [4.85, 24.25, 121.25, 606.25, 3031.25, 3565.0, 4212.0, 5125.0, 6000.0]
}

# ==================== ИГРА БАШНЯ ====================
async def tower_game(update: Update, context: ContextTypes.DEFAULT_TYPE):
    user = update.effective_user
    user_data = db.get_user(user.id)
    
    if len(context.args) < 2:
        help_text = (
            "🛕 <b>ИГРА В БАШНЮ</b>\n\n"
            "📝 <b>Формат:</b> <code>/башня [ставка] [мин 1-4]</code>\n\n"
            "🎯 <b>Примеры:</b>\n"
            "<code>/башня 100 1</code>\n"
            "<code>/башня 500 2</code>\n\n"
            "💰 <b>Коэффициенты (9 этажей):</b>\n"
            "1 мина: 1 • x1.21 → 2 • x1.52 → 3 • x1.89 → 4 • x2.37 → 5 • x2.96 → 6 • x3.70 → 7 • x4.63 → 8 • x5.78 → 9 • x7.23\n"
            "2 мины: 1 • x1.62 → 2 • x2.69 → 3 • x4.49 → 4 • x7.48 → 5 • x12.47 → 6 • x20.79 → 7 • x34.65 → 8 • x57.75 → 9 • x96.25\n"
            "3 мины: 1 • x2.42 → 2 • x6.06 → 3 • x15.16 → 4 • x37.89 → 5 • x94.73 → 6 • x236.82 → 7 • x592.04 → 8 • x900.0 → 9 • x1233.0\n"
            "4 мины: 1 • x4.85 → 2 • x24.25 → 3 • x121.25 → 4 • x606.25 → 5 • x3031.25 → 6 • x3565.0 → 7 • x4212.0 → 8 • x5125.0 → 9 • x6000.0\n\n"
            "🏗 <b>Максимум этажей:</b> 9"
        )
        await update.message.reply_text(help_text, parse_mode=ParseMode.HTML)
        return
    
    try:
        bet = int(context.args[0])
        mines_count = int(context.args[1])
    except ValueError:
        await update.message.reply_text("❌ Неверный формат! Пример: /башня 100 1")
        return
    
    if mines_count < 1 or mines_count > 4:
        await update.message.reply_text("❌ Количество мин: 1-4!")
        return
    
    if bet <= 0:
        await update.message.reply_text("❌ Ставка должна быть > 0!")
        return
    
    if user_data['balance'] < bet:
        await update.message.reply_text(f"❌ Недостаточно средств! Баланс: {user_data['balance']:,} Vscoin")
        return
    
    # Списываем ставку
    user_data['balance'] -= bet
    db.update_user(user.id, user_data)
    
    # Создаем 9 этажей (максимум)
    mine_positions = []
    for floor in range(9):
        # Генерируем уникальные позиции мин для каждого этажа
        floor_mines = random.sample(range(5), mines_count)
        mine_positions.append(floor_mines)
    
    # Получаем коэффициенты для выбранного количества мин
    multipliers = TOWER_MULTIPLIERS.get(mines_count, TOWER_MULTIPLIERS[1])
    
    # ТЕПЕРЬ ПРАВИЛЬНО: первый этаж имеет коэффициент multipliers[0]
    game_data = {
        'type': 'tower',
        'bet': bet,
        'mines_count': mines_count,
        'mine_positions': mine_positions,
        'multipliers': multipliers,
        'current_floor': 0,  # Текущий этаж (от 0 до 8)
        'current_multiplier': 1.0,  # Начинаем с 1.0, но показываем multipliers[0] как следующий
        'selected_cells': [],
        'floor_displays': ["⬜⬜⬜⬜⬜"] * 9,  # Белые квадраты для каждого этажа
        'game_state': 'playing'  # Состояние игры
    }
    
    user_data['active_game'] = game_data
    db.update_user(user.id, user_data)
    
    # Синий ник игрока
    user_link = f'<a href="tg://user?id={user.id}">{user.first_name}</a>'
    
    # Формируем текст цепочки уровней
    chain_text = "🔝 Уровни:\n"
    for i in range(min(5, len(multipliers))):
        if i == 0:
            chain_text += f"1 • x{multipliers[i]:.2f}"
        else:
            chain_text += f" → {i+1} • x{multipliers[i]:.2f}"
    if len(multipliers) > 5:
        chain_text += " → ..."
    
    # Создаем клавиатуру для первого этажа (СНИЗУ ВВЕРХ)
    keyboard = [
        # Первый этаж (самый нижний)
        [InlineKeyboardButton("1", callback_data=f"tower_0_0"),
         InlineKeyboardButton("2", callback_data=f"tower_0_1"),
         InlineKeyboardButton("3", callback_data=f"tower_0_2"),
         InlineKeyboardButton("4", callback_data=f"tower_0_3"),
         InlineKeyboardButton("5", callback_data=f"tower_0_4")]
    ]
    
    # Кнопка отмены только на первом этаже
    keyboard.append([InlineKeyboardButton("❌ Отменить", callback_data="tower_cancel")])
    
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    # Следующий множитель - это множитель для первого этажа
    next_multiplier = multipliers[0]
    potential_win = int(bet * next_multiplier)
    
    await update.message.reply_text(
        f"{user_link}\n"
        f"🏗️ Башня · Начни игру!\n"
        f"·····················\n"
        f"💣 Мин: {mines_count}\n"
        f"💸 Ставка: {bet:,} Vscoin\n"
        f"📈 Следующий: x{next_multiplier:.2f} / {potential_win:,} Vscoin\n\n"
        f"{chain_text}",
        parse_mode=ParseMode.HTML,
        reply_markup=reply_markup
    )

async def tower_callback(update: Update, context: ContextTypes.DEFAULT_TYPE):
    query = update.callback_query
    await query.answer()
    
    user = query.from_user
    user_data = db.get_user(user.id)
    
    # Проверяем активную игру
    if not user_data.get('active_game') or user_data['active_game'].get('type') != 'tower':
        await query.edit_message_text("❌ Активная игра не найдена")
        return
    
    game_data = user_data['active_game']
    
    # Обработка отмены
    if query.data == "tower_cancel":
        if game_data['current_floor'] == 0:  # Можно отменить только на первом этаже
            user_data['balance'] += game_data['bet']
            user_data['active_game'] = None
            db.update_user(user.id, user_data)
            await query.edit_message_text("✅ Игра отменена. Ставка возвращена.")
        else:
            await query.answer("❌ Нельзя отменить после первого хода")
        return
    
    # Обработка вывода средств
    if query.data == "tower_cashout":
        win_amount = int(game_data['bet'] * game_data['current_multiplier'])
        user_data['balance'] += win_amount
        
        # Статистика
        if not user_data.get('games_played'):
            user_data['games_played'] = 0
            user_data['wins'] = 0
            user_data['won_amount'] = 0
        user_data['games_played'] += 1
        user_data['wins'] += 1
        user_data['won_amount'] += win_amount
        
        user_data['active_game'] = None
        db.update_user(user.id, user_data)
        
        # Создаем финальную клавиатуру с результатом
        keyboard = create_final_tower_keyboard(game_data)
        
        reply_markup = InlineKeyboardMarkup(keyboard)
        
        await query.edit_message_text(
            f"🎉 Вы забрали выигрыш!\n"
            f"💰 Выигрыш: {win_amount:,} Vscoin\n"
            f"📈 Множитель: x{game_data['current_multiplier']:.2f}\n"
            f"💰 Новый баланс: {user_data['balance']:,} Vscoin",
            reply_markup=reply_markup
        )
        return
    
    # Обработка выбора ячейки
    parts = query.data.split('_')
    if len(parts) != 3 or parts[0] != 'tower':
        return
    
    try:
        floor = int(parts[1])
        cell = int(parts[2])
    except ValueError:
        return
    
    # Проверяем, что это текущий этаж
    if floor != game_data['current_floor']:
        await query.answer(f"Это не текущий этаж! Текущий этаж: {game_data['current_floor'] + 1}")
        return
    
    # Проверяем, попал ли на мину
    if cell in game_data['mine_positions'][floor]:
        # Игрок проиграл
        if not user_data.get('games_played'):
            user_data['games_played'] = 0
            user_data['losses'] = 0
            user_data['lost_amount'] = 0
        user_data['games_played'] += 1
        user_data['losses'] += 1
        user_data['lost_amount'] += game_data['bet']
        user_data['active_game'] = None
        db.update_user(user.id, user_data)
        
        # Создаем клавиатуру с результатом
        keyboard = create_final_tower_keyboard(game_data, floor, cell, is_mine=True)
        
        reply_markup = InlineKeyboardMarkup(keyboard)
        
        await query.edit_message_text(
            f"💥 Вы попали на мину на этаже {floor + 1}!\n"
            f"💸 Проигрыш: {game_data['bet']:,} Vscoin\n"
            f"💰 Новый баланс: {user_data['balance']:,} Vscoin",
            reply_markup=reply_markup
        )
        return
    
    # Игрок выбрал безопасную ячейку
    game_data['selected_cells'].append(cell)
    
    # Обновляем отображение этажа
    display = list(game_data['floor_displays'][floor])
    display[cell] = '💎'
    game_data['floor_displays'][floor] = ''.join(display)
    
    # Увеличиваем текущий этаж
    game_data['current_floor'] += 1
    
    # Обновляем текущий множитель
    # ВАЖНО: текущий множитель = множитель для ПРОЙДЕННОГО этажа
    # Для этажа N (0-8) множитель из multipliers[N]
    if game_data['current_floor'] <= len(game_data['multipliers']):
        game_data['current_multiplier'] = game_data['multipliers'][game_data['current_floor'] - 1]
    
    # Проверяем, достигли ли максимального этажа
    if game_data['current_floor'] >= 9:
        win_amount = int(game_data['bet'] * game_data['current_multiplier'])
        user_data['balance'] += win_amount
        
        # Статистика
        if not user_data.get('games_played'):
            user_data['games_played'] = 0
            user_data['wins'] = 0
            user_data['won_amount'] = 0
        user_data['games_played'] += 1
        user_data['wins'] += 1
        user_data['won_amount'] += win_amount
        
        user_data['active_game'] = None
        db.update_user(user.id, user_data)
        
        # Создаем финальную клавиатуру
        keyboard = create_final_tower_keyboard(game_data)
        
        reply_markup = InlineKeyboardMarkup(keyboard)
        
        await query.edit_message_text(
            f"🎉 Поздравляем! Вы прошли всю башню!\n"
            f"💰 Выигрыш: {win_amount:,} Vscoin\n"
            f"📈 Множитель: x{game_data['current_multiplier']:.2f}\n"
            f"💰 Новый баланс: {user_data['balance']:,} Vscoin",
            reply_markup=reply_markup
        )
        return
    
    # Сохраняем обновленную игру
    user_data['active_game'] = game_data
    db.update_user(user.id, user_data)
    
    # Формируем текст для следующего этажа
    user_link = f'<a href="tg://user?id={user.id}">{user.first_name}</a>'
    
    # Следующий множитель
    next_floor = game_data['current_floor']  # Следующий этаж (0-8)
    if next_floor < len(game_data['multipliers']):
        next_multiplier = game_data['multipliers'][next_floor]
    else:
        next_multiplier = game_data['multipliers'][-1]
    
    current_win = int(game_data['bet'] * game_data['current_multiplier'])
    potential_next_win = int(game_data['bet'] * next_multiplier)
    
    # Формируем цепочку уровней
    chain_text = "🔝 Уровни:\n"
    start = max(0, next_floor - 2)
    end = min(len(game_data['multipliers']), start + 5)
    
    for i in range(start, end):
        if i == next_floor:
            chain_text += f"<b>{i+1} • x{game_data['multipliers'][i]:.2f}</b>"
        else:
            chain_text += f"{i+1} • x{game_data['multipliers'][i]:.2f}"
        
        if i < end - 1:
            chain_text += " → "
    
    # Создаем клавиатуру для следующего этажа
    keyboard = []
    
    # Показываем пройденные этажи (снизу вверх)
    for floor_num in range(game_data['current_floor']):
        row = []
        for cell_num in range(5):
            if floor_num < len(game_data['selected_cells']):
                if cell_num == game_data['selected_cells'][floor_num]:
                    row.append(InlineKeyboardButton("💎", callback_data="tower_view"))
                else:
                    if cell_num in game_data['mine_positions'][floor_num]:
                        row.append(InlineKeyboardButton("💣", callback_data="tower_view"))
                    else:
                        row.append(InlineKeyboardButton("⬜", callback_data="tower_view"))
            else:
                row.append(InlineKeyboardButton("⬜", callback_data="tower_view"))
        keyboard.append(row)
    
    # Текущий этаж (следующий для выбора)
    current_row = []
    for i in range(5):
        current_row.append(InlineKeyboardButton(str(i+1), callback_data=f"tower_{game_data['current_floor']}_{i}"))
    keyboard.append(current_row)
    
    # Переворачиваем клавиатуру (снизу вверх)
    keyboard.reverse()
    
    # Кнопки действий
    keyboard.append([InlineKeyboardButton(
        f"💰 Забрать {current_win:,} Vscoin", 
        callback_data="tower_cashout"
    )])
    
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    await query.edit_message_text(
        f"{user_link}\n"
        f"🏗️ Башня · Игра идёт\n"
        f"·····················\n"
        f"💣 Мин: {game_data['mines_count']}\n"
        f"💸 Ставка: {game_data['bet']:,} Vscoin\n"
        f"📈 Текущий: x{game_data['current_multiplier']:.2f} / {current_win:,} Vscoin\n"
        f"🎯 Следующий: x{next_multiplier:.2f} / {potential_next_win:,} Vscoin\n\n"
        f"{chain_text}",
        parse_mode=ParseMode.HTML,
        reply_markup=reply_markup
    )

def create_final_tower_keyboard(game_data, last_floor=None, last_cell=None, is_mine=False):
    """Создает финальную клавиатуру для игры в башню"""
    keyboard = []
    
    for floor in range(9):
        row = []
        for cell in range(5):
            if floor < len(game_data.get('selected_cells', [])):
                # Пройденные этажи
                if cell == game_data['selected_cells'][floor]:
                    row.append(InlineKeyboardButton("💎", callback_data="tower_finished"))
                elif cell in game_data['mine_positions'][floor]:
                    row.append(InlineKeyboardButton("💣", callback_data="tower_finished"))
                else:
                    row.append(InlineKeyboardButton("⬜", callback_data="tower_finished"))
            else:
                # Непройденные этажи
                if floor == last_floor and cell == last_cell and is_mine:
                    row.append(InlineKeyboardButton("💥", callback_data="tower_finished"))
                elif cell in game_data['mine_positions'][floor]:
                    row.append(InlineKeyboardButton("💣", callback_data="tower_finished"))
                else:
                    row.append(InlineKeyboardButton("⬜", callback_data="tower_finished"))
        keyboard.append(row)
    
    # Переворачиваем клавиатуру (снизу вверх)
    keyboard.reverse()
    
    if is_mine:
        keyboard.append([InlineKeyboardButton("💥 Игра завершена", callback_data="tower_finished")])
    else:
        keyboard.append([InlineKeyboardButton("🎮 Игра завершена", callback_data="tower_finished")])
    
    return keyboard

async def tower_finished_callback(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """Обработчик для завершенной игры"""
    query = update.callback_query
    await query.answer("Игра уже завершена!")
# ==================== 袠袚袪袗 HILO ====================

# ============ 袠袚袪袗 HILO ============

# ============ 袠袚袪袗 HILO (袠小袩袪袗袙袥袝袧袧袗携 袙袝袪小袠携) ============
# ==================== ПОЛНАЯ ИГРА HILO ====================
import random
from telegram import Update, InlineKeyboardButton, InlineKeyboardMarkup
from telegram.ext import ContextTypes
from telegram.constants import ParseMode

# Карты и их значения
CARD_VALUES = {
    '2': 2, '3': 3, '4': 4, '5': 5, '6': 6, '7': 7, '8': 8, '9': 9, 
    '10': 10, 'J': 11, 'Q': 12, 'K': 13, 'A': 14
}
CARD_SUITS = ['♠', '♥', '♦', '♣']

def get_card_value(card):
    """Получить числовое значение карты"""
    return CARD_VALUES[card[:-1]]

def calculate_probability(current_card, next_higher=True):
    """Рассчитать вероятность следующей карты"""
    current_value = get_card_value(current_card)
    
    if next_higher:
        # Вероятность что следующая карта будет выше
        higher_cards = sum(1 for val in CARD_VALUES.values() if val > current_value)
        total_cards = len(CARD_VALUES) - 1  # -1 текущая карта
        probability = higher_cards / total_cards if total_cards > 0 else 0
        multiplier = 1 / probability if probability > 0 else 1
    else:
        # Вероятность что следующая карта будет ниже
        lower_cards = sum(1 for val in CARD_VALUES.values() if val < current_value)
        total_cards = len(CARD_VALUES) - 1
        probability = lower_cards / total_cards if total_cards > 0 else 0
        multiplier = 1 / probability if probability > 0 else 1
    
    return min(probability * 100, 100), max(multiplier, 1.0)

def generate_random_card():
    """Сгенерировать случайную карту"""
    value = random.choice(list(CARD_VALUES.keys()))
    suit = random.choice(CARD_SUITS)
    return f"{value}{suit}"

def format_number(num):
    """Форматирование чисел"""
    if num >= 1000000000:
        return f"{num/1000000000:.2f}�ܧܧ�".replace('.', ',')
    elif num >= 1000000:
        return f"{num/1000000:.2f}M".replace('.', ',')
    elif num >= 1000:
        return f"{num/1000:.1f}K".replace('.', ',')
    return str(num)

def parse_bet(text, user_balance=None):
    """Парсинг ставки"""
    text = text.lower().replace(' ', '').replace(',', '.')
    
    if text == 'все' or text == 'all':
        return user_balance if user_balance is not None else 0
    
    if 'кк' in text:
        num = float(text.replace('кк', '')) * 1000000
    elif 'к' in text:
        num = float(text.replace('к', '')) * 1000
    elif 'b' in text:
        num = float(text.replace('�ܧܧ�', '')) * 1000000000
    elif 'm' in text:
        num = float(text.replace('m', '')) * 1000000
    elif 'k' in text:
        num = float(text.replace('k', '')) * 1000
    else:
        try:
            num = float(text)
        except ValueError:
            return 0
    
    return int(num)

async def hilo_command(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """Команда /hilo - начало игры"""
    user = update.effective_user
    user_data = db.get_user(user.id)
    
    if len(context.args) < 1:
        help_text = (
            "🍀 <b>ИГРА HILO</b>\n\n"
            "📝 <b>Формат:</b> <code>/hilo [ставка]</code>\n\n"
            "🎯 <b>Пример:</b>\n"
            "<code>/hilo 100</code>\n"
            "<code>/hilo 1000</code>\n\n"
            "💰 <b>Правила:</b>\n"
            "• Угадай будет следующая карта выше или ниже\n"
            "• Чем меньше вероятность - тем больше множитель\n"
            "• Максимум 3 хода подряд\n"
            "• Одинаковые карты - игра продолжается\n"
            "• Можно забрать выигрыш в любой момент\n\n"
            "🎴 <b>Значения карт:</b>\n"
            "2 < 3 < 4 < 5 < 6 < 7 < 8 < 9 < 10 < J < Q < K < A"
        )
        await update.message.reply_text(help_text, parse_mode=ParseMode.HTML)
        return
    
    try:
        bet = parse_bet(context.args[0], user_data['balance'])
    except:
        await update.message.reply_text("❌ Неверный формат! Пример: /hilo 100")
        return
    
    if bet <= 0:
        await update.message.reply_text("❌ Ставка должна быть > 0!")
        return
    
    if user_data['balance'] < bet:
        await update.message.reply_text(f"❌ Недостаточно средств! Баланс: {user_data['balance']:,} VsCoin")
        return
    
    # Проверяем, не играет ли уже пользователь
    if user_data.get('active_game'):
        await update.message.reply_text("❌ У вас уже есть активная игра!")
        return
    
    # Вычитаем ставку
    user_data['balance'] -= bet
    
    # Генерируем первую карту
    current_card = generate_random_card()
    
    # Создаем данные игры
    game_data = {
        'type': 'hilo',
        'user_id': user.id,
        'bet': bet,
        'current_card': current_card,
        'previous_cards': [],
        'previous_multipliers': [],
        'current_multiplier': 1.0,
        'current_round': 1,
        'max_rounds': 3,
        'game_state': 'waiting_start',
        'created_at': datetime.datetime.now().isoformat()
    }
    
    user_data['active_game'] = game_data
    db.update_user(user.id, user_data)
    
    # Синий ник
    user_link = f'<a href="tg://user?id={user.id}">{user.first_name}</a>'
    
    keyboard = [
        [InlineKeyboardButton("▶️ Запустить", callback_data=f"hilo_start_{user.id}")],
        [InlineKeyboardButton("❌ Отменить", callback_data=f"hilo_cancel_{user.id}")]
    ]
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    await update.message.reply_text(
        f"{user_link}\n"
        f"🍀 HiLo · начни игру!\n"
        f"·····················\n"
        f"💸 Ставка: {bet:,} VsCoin",
        parse_mode=ParseMode.HTML,
        reply_markup=reply_markup
    )

async def hilo_callback(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """Главный обработчик callback для HiLo"""
    query = update.callback_query
    await query.answer()
    
    user = query.from_user
    data = query.data
    
    # Извлекаем user_id из callback данных
    parts = data.split('_')
    if len(parts) >= 3:
        callback_user_id = int(parts[2])
        
        # Проверяем, что кнопку нажал тот же пользователь
        if user.id != callback_user_id:
            await query.answer("❌ Это не ваша игра!", show_alert=True)
            return
    
    if data.startswith("hilo_start_"):
        await start_hilo_game(query)
    
    elif data.startswith("hilo_cancel_"):
        await cancel_hilo_game(query)
    
    elif data.startswith("hilo_higher_"):
        await process_hilo_choice(query, "higher")
    
    elif data.startswith("hilo_lower_"):
        await process_hilo_choice(query, "lower")
    
    elif data.startswith("hilo_cashout_"):
        await cashout_hilo(query)
    
    elif data.startswith("hilo_refresh_"):
        await refresh_hilo_card(query)
    
    elif data.startswith("hilo_finished_"):
        await query.answer("Игра уже завершена!")

async def start_hilo_game(query):
    """Начало игры HiLo после нажатия кнопки"""
    user = query.from_user
    user_data = db.get_user(user.id)
    
    if not user_data.get('active_game') or user_data['active_game'].get('type') != 'hilo':
        await query.edit_message_text("❌ Игра не найдена")
        return
    
    game_data = user_data['active_game']
    
    # Проверяем состояние игры
    if game_data['game_state'] != 'waiting_start':
        await query.answer("❌ Игра уже началась!", show_alert=True)
        return
    
    # Меняем состояние игры
    game_data['game_state'] = 'playing'
    current_card = game_data['current_card']
    
    # Рассчитываем вероятности
    higher_prob, higher_mult = calculate_probability(current_card, next_higher=True)
    lower_prob, lower_mult = calculate_probability(current_card, next_higher=False)
    
    user_data['active_game'] = game_data
    db.update_user(user.id, user_data)
    
    # Синий ник
    user_link = f'<a href="tg://user?id={user.id}">{user.first_name}</a>'
    
    keyboard = [
        [
            InlineKeyboardButton(f"⬆️ {higher_prob:.0f}% (x{higher_mult:.2f})", 
                               callback_data=f"hilo_higher_{user.id}"),
            InlineKeyboardButton(f"⬇️ {lower_prob:.0f}% (x{lower_mult:.2f})", 
                               callback_data=f"hilo_lower_{user.id}")
        ],
        [InlineKeyboardButton(f"🔄 Обновить карту {game_data['current_round']}/{game_data['max_rounds']}", 
                           callback_data=f"hilo_refresh_{user.id}")]
    ]
    
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    await query.edit_message_text(
        f"{user_link}\n"
        f"↕️ HiLo · игра идёт.\n"
        f"·····················\n"
        f"💸 Ставка: {game_data['bet']:,} VsCoin\n\n"
        f"🃏 Карта: {current_card}\n\n"
        f"🫵 Какая будет след. карта?\n"
        f"⬆️ {higher_prob:.0f}% (x{higher_mult:.2f}) • ⬇️ {lower_prob:.0f}% (x{lower_mult:.2f})",
        parse_mode=ParseMode.HTML,
        reply_markup=reply_markup
    )

async def process_hilo_choice(query, choice):
    """Обработка выбора выше/ниже"""
    user = query.from_user
    user_data = db.get_user(user.id)
    
    if not user_data.get('active_game') or user_data['active_game'].get('type') != 'hilo':
        await query.edit_message_text("❌ Игра не найдена")
        return
    
    game_data = user_data['active_game']
    current_card = game_data['current_card']
    current_value = get_card_value(current_card)
    
    # Генерируем новую карту
    new_card = generate_random_card()
    new_value = get_card_value(new_card)
    
    # Проверяем угадал ли игрок
    is_correct = False
    same_value = False
    
    if choice == "higher" and new_value > current_value:
        is_correct = True
    elif choice == "lower" and new_value < current_value:
        is_correct = True
    elif new_value == current_value:
        # Если карта одинакового значения - игра продолжается
        is_correct = True
        same_value = True
    else:
        is_correct = False
    
    if is_correct:
        # Игрок угадал или карта одинаковая
        if not same_value:  # Только если не одинаковая карта
            # Получаем множитель для этого хода
            higher_prob, higher_mult = calculate_probability(current_card, next_higher=True)
            lower_prob, lower_mult = calculate_probability(current_card, next_higher=False)
            
            current_multiplier = higher_mult if choice == "higher" else lower_mult
            game_data['current_multiplier'] *= current_multiplier
            
            # Добавляем в историю с множителем
            game_data['previous_cards'].append(current_card)
            game_data['previous_multipliers'].append(current_multiplier)
        else:
            # Для одинаковых карт - добавляем без изменения множителя
            game_data['previous_cards'].append(current_card)
            game_data['previous_multipliers'].append(1.0)  # x1
        
        # Обновляем текущую карту
        game_data['current_card'] = new_card
        game_data['current_round'] += 1
        
        # Проверяем максимальное количество раундов
        if game_data['current_round'] > game_data['max_rounds']:
            # Автоматически завершаем с выигрышем
            await finish_hilo_win(query, game_data, user_data)
            return
        
        user_data['active_game'] = game_data
        db.update_user(user.id, user_data)
        
        # Синий ник
        user_link = f'<a href="tg://user?id={user.id}">{user.first_name}</a>'
        
        # Рассчитываем вероятности для новой карты
        higher_prob_new, higher_mult_new = calculate_probability(new_card, next_higher=True)
        lower_prob_new, lower_mult_new = calculate_probability(new_card, next_higher=False)
        
        # Форматируем историю карт
        history_text = ""
        if game_data['previous_cards']:
            history_text = "📥 Предыдущие:\n"
            for i, (card, mult) in enumerate(zip(game_data['previous_cards'], game_data['previous_multipliers'])):
                history_text += f"x{mult:.2f} • {card}"
                if i < len(game_data['previous_cards']) - 1:
                    history_text += "\n"
        
        keyboard = [
            [
                InlineKeyboardButton(f"⬆️ {higher_prob_new:.0f}% (x{higher_mult_new:.2f})", 
                                   callback_data=f"hilo_higher_{user.id}"),
                InlineKeyboardButton(f"⬇️ {lower_prob_new:.0f}% (x{lower_mult_new:.2f})", 
                                   callback_data=f"hilo_lower_{user.id}")
            ]
        ]
        
        # Если есть попытки обновления
        refresh_used = game_data['current_round'] - 1
        refresh_left = game_data['max_rounds'] - refresh_used
        if refresh_left > 0:
            keyboard.append([InlineKeyboardButton(f"🔄 Обновить карту {refresh_used}/{game_data['max_rounds']}", 
                                               callback_data=f"hilo_refresh_{user.id}")])
        
        # Кнопка забрать выигрыш (появляется после первого успешного хода)
        if len(game_data['previous_cards']) > 0:
            win_amount = int(game_data['bet'] * game_data['current_multiplier'])
            keyboard.append([InlineKeyboardButton(f"💰 Забрать {win_amount:,} VsCoin", 
                                                callback_data=f"hilo_cashout_{user.id}")])
        
        reply_markup = InlineKeyboardMarkup(keyboard)
        
        win_amount_display = int(game_data['bet'] * game_data['current_multiplier'])
        
        message_text = (
            f"{user_link}\n"
            f"↕️ HiLo · игра идёт.\n"
            f"·····················\n"
            f"💸 Ставка: {game_data['bet']:,} VsCoin\n"
        )
        
        if len(game_data['previous_cards']) > 0:
            message_text += f"💰 Выигрыш: x{game_data['current_multiplier']:.2f} / {win_amount_display:,} VsCoin\n\n"
        else:
            message_text += "\n"
        
        message_text += (
            f"🃏 Карта: {new_card}\n"
        )
        
        if history_text:
            message_text += f"{history_text}\n\n"
        
        message_text += (
            f"🫵 Какая будет след. карта?\n"
            f"⬆️ {higher_prob_new:.0f}% (x{higher_mult_new:.2f}) • ⬇️ {lower_prob_new:.0f}% (x{lower_mult_new:.2f})"
        )
        
        await query.edit_message_text(
            message_text,
            parse_mode=ParseMode.HTML,
            reply_markup=reply_markup
        )
        
    else:
        # Игрок проиграл
        await finish_hilo_lose(query, game_data, user_data, current_card, new_card)

async def finish_hilo_win(query, game_data, user_data):
    """Завершение игры с выигрышем"""
    user = query.from_user
    win_amount = int(game_data['bet'] * game_data['current_multiplier'])
    
    # Начисляем выигрыш
    user_data['balance'] += win_amount
    user_data['games_played'] = user_data.get('games_played', 0) + 1
    user_data['wins'] = user_data.get('wins', 0) + 1
    user_data['won_amount'] = user_data.get('won_amount', 0) + win_amount
    
    # Форматируем историю карт
    history_text = ""
    if game_data['previous_cards']:
        history_text = "📥 Предыдущие:\n"
        for i, (card, mult) in enumerate(zip(game_data['previous_cards'], game_data['previous_multipliers'])):
            history_text += f"x{mult:.2f} • {card}"
            if i < len(game_data['previous_cards']) - 1:
                history_text += "\n"
    
    # Удаляем активную игру
    user_data['active_game'] = None
    db.update_user(user.id, user_data)
    
    # Синий ник
    user_link = f'<a href="tg://user?id={user.id}">{user.first_name}</a>'
    
    # Создаем финальную клавиатуру
    keyboard = [[InlineKeyboardButton("🎮 Игра завершена", callback_data=f"hilo_finished_{user.id}")]]
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    cards_guessed = len(game_data['previous_cards'])
    
    message_text = (
        f"{user_link}\n"
        f"🔥 HiLo · Победа! ✅\n"
        f"·····················\n"
        f"💸 Ставка: {game_data['bet']:,} VsCoin\n"
        f"💰 Выигрыш: x{game_data['current_multiplier']:.2f} / {win_amount:,} VsCoin\n\n"
        f"🃏 Карта: {game_data['current_card']}\n"
    )
    
    if history_text:
        message_text += f"{history_text}\n\n"
    
    message_text += f"Ты угадал {cards_guessed} карт! 🥳"
    
    await query.edit_message_text(
        message_text,
        parse_mode=ParseMode.HTML,
        reply_markup=reply_markup
    )

async def finish_hilo_lose(query, game_data, user_data, current_card, new_card):
    """Завершение игры с проигрышем"""
    user = query.from_user
    
    # Обновляем статистику
    user_data['games_played'] = user_data.get('games_played', 0) + 1
    user_data['losses'] = user_data.get('losses', 0) + 1
    user_data['lost_amount'] = user_data.get('lost_amount', 0) + game_data['bet']
    
    # Форматируем историю карт
    history_text = ""
    if game_data['previous_cards']:
        history_text = "📥 Предыдущие:\n"
        for i, (card, mult) in enumerate(zip(game_data['previous_cards'], game_data['previous_multipliers'])):
            history_text += f"x{mult:.2f} • {card}"
            if i < len(game_data['previous_cards']) - 1:
                history_text += "; "
    
    # Удаляем активную игру
    user_data['active_game'] = None
    db.update_user(user.id, user_data)
    
    # Синий ник
    user_link = f'<a href="tg://user?id={user.id}">{user.first_name}</a>'
    
    # Создаем финальную клавиатуру
    keyboard = [[InlineKeyboardButton("🎮 Игра завершена", callback_data=f"hilo_finished_{user.id}")]]
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    message_text = (
        f"{user_link}\n"
        f"💥 HiLo · Проигрыш!\n"
        f"·····················\n"
        f"💸 Ставка: {game_data['bet']:,} VsCoin\n\n"
        f"🃏 Карта: {new_card}\n"
    )
    
    if history_text:
        message_text += f"{history_text}\n\n"
    
    message_text += "Ты не угадал карту! 😥"
    
    await query.edit_message_text(
        message_text,
        parse_mode=ParseMode.HTML,
        reply_markup=reply_markup
    )

async def refresh_hilo_card(query):
    """Обновление карты без изменения множителя"""
    user = query.from_user
    user_data = db.get_user(user.id)
    
    if not user_data.get('active_game') or user_data['active_game'].get('type') != 'hilo':
        await query.edit_message_text("❌ Игра не найдена")
        return
    
    game_data = user_data['active_game']
    
    # Проверяем, можно ли еще обновлять
    refresh_used = game_data['current_round'] - 1
    if refresh_used >= game_data['max_rounds']:
        await query.answer("❌ Лимит обновлений исчерпан", show_alert=True)
        return
    
    # Генерируем новую карту
    new_card = generate_random_card()
    game_data['current_card'] = new_card
    game_data['current_round'] += 1
    
    # Проверяем максимальное количество раундов
    if game_data['current_round'] > game_data['max_rounds']:
        # Автоматически завершаем с выигрышем
        await finish_hilo_win(query, game_data, user_data)
        return
    
    user_data['active_game'] = game_data
    db.update_user(user.id, user_data)
    
    # Рассчитываем вероятности для новой карты
    higher_prob, higher_mult = calculate_probability(new_card, next_higher=True)
    lower_prob, lower_mult = calculate_probability(new_card, next_higher=False)
    
    # Синий ник
    user_link = f'<a href="tg://user?id={user.id}">{user.first_name}</a>'
    
    # Форматируем историю карт
    history_text = ""
    if game_data['previous_cards']:
        history_text = "📥 Предыдущие:\n"
        for i, (card, mult) in enumerate(zip(game_data['previous_cards'], game_data['previous_multipliers'])):
            history_text += f"x{mult:.2f} • {card}"
            if i < len(game_data['previous_cards']) - 1:
                history_text += "\n"
    
    keyboard = [
        [
            InlineKeyboardButton(f"⬆️ {higher_prob:.0f}% (x{higher_mult:.2f})", 
                               callback_data=f"hilo_higher_{user.id}"),
            InlineKeyboardButton(f"⬇️ {lower_prob:.0f}% (x{lower_mult:.2f})", 
                               callback_data=f"hilo_lower_{user.id}")
        ]
    ]
    
    # Если есть попытки обновления
    refresh_left = game_data['max_rounds'] - refresh_used - 1
    if refresh_left > 0:
        keyboard.append([InlineKeyboardButton(f"🔄 Обновить карту {refresh_used + 1}/{game_data['max_rounds']}", 
                                           callback_data=f"hilo_refresh_{user.id}")])
    
    # Кнопка забрать выигрыш
    win_amount = int(game_data['bet'] * game_data['current_multiplier'])
    keyboard.append([InlineKeyboardButton(f"💰 Забрать {win_amount:,} VsCoin", 
                                        callback_data=f"hilo_cashout_{user.id}")])
    
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    win_amount_display = int(game_data['bet'] * game_data['current_multiplier'])
    
    message_text = (
        f"{user_link}\n"
        f"↕️ HiLo · игра идёт.\n"
        f"·····················\n"
        f"💸 Ставка: {game_data['bet']:,} VsCoin\n"
        f"💰 Выигрыш: x{game_data['current_multiplier']:.2f} / {win_amount_display:,} VsCoin\n\n"
        f"🃏 Карта: {new_card}\n"
    )
    
    if history_text:
        message_text += f"{history_text}\n\n"
    
    message_text += (
        f"🫵 Какая будет след. карта?\n"
        f"⬆️ {higher_prob:.0f}% (x{higher_mult:.2f}) • ⬇️ {lower_prob:.0f}% (x{lower_mult:.2f})"
    )
    
    await query.edit_message_text(
        message_text,
        parse_mode=ParseMode.HTML,
        reply_markup=reply_markup
    )

async def cashout_hilo(query):
    """Забрать выигрыш в HiLo"""
    user = query.from_user
    user_data = db.get_user(user.id)
    
    if not user_data.get('active_game') or user_data['active_game'].get('type') != 'hilo':
        await query.edit_message_text("❌ Игра не найдена")
        return
    
    game_data = user_data['active_game']
    win_amount = int(game_data['bet'] * game_data['current_multiplier'])
    
    # Начисляем выигрыш
    user_data['balance'] += win_amount
    user_data['games_played'] = user_data.get('games_played', 0) + 1
    user_data['wins'] = user_data.get('wins', 0) + 1
    user_data['won_amount'] = user_data.get('won_amount', 0) + win_amount
    
    # Форматируем историю карт
    history_text = ""
    if game_data['previous_cards']:
        history_text = "📥 Предыдущие:\n"
        for i, (card, mult) in enumerate(zip(game_data['previous_cards'], game_data['previous_multipliers'])):
            history_text += f"x{mult:.2f} • {card}"
            if i < len(game_data['previous_cards']) - 1:
                history_text += "\n"
    
    # Удаляем активную игру
    user_data['active_game'] = None
    db.update_user(user.id, user_data)
    
    # Синий ник
    user_link = f'<a href="tg://user?id={user.id}">{user.first_name}</a>'
    
    # Создаем финальную клавиатуру
    keyboard = [[InlineKeyboardButton("🎮 Игра завершена", callback_data=f"hilo_finished_{user.id}")]]
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    cards_guessed = len(game_data['previous_cards'])
    
    message_text = (
        f"{user_link}\n"
        f"🔥 HiLo · Победа! ✅\n"
        f"·····················\n"
        f"💸 Ставка: {game_data['bet']:,} VsCoin\n"
        f"💰 Выигрыш: x{game_data['current_multiplier']:.2f} / {win_amount:,} VsCoin\n\n"
        f"🃏 Карта: {game_data['current_card']}\n"
    )
    
    if history_text:
        message_text += f"{history_text}\n\n"
    
    message_text += f"Ты угадал {cards_guessed} карт! 🥳"
    
    await query.edit_message_text(
        message_text,
        parse_mode=ParseMode.HTML,
        reply_markup=reply_markup
    )

async def cancel_hilo_game(query):
    """Отмена игры HiLo"""
    user = query.from_user
    user_data = db.get_user(user.id)
    
    if not user_data.get('active_game') or user_data['active_game'].get('type') != 'hilo':
        await query.edit_message_text("❌ Игра не найдена")
        return
    
    game_data = user_data['active_game']
    
    # Проверяем состояние игры (можно отменить только если не начата)
    if game_data['game_state'] != 'waiting_start':
        await query.answer("❌ Нельзя отменить после начала игры!", show_alert=True)
        return
    
    # Возвращаем ставку
    user_data['balance'] += game_data['bet']
    
    # Удаляем активную игру
    user_data['active_game'] = None
    db.update_user(user.id, user_data)
    
    await query.edit_message_text("✅ Игра отменена. Ставка возвращена.")

# ==================== РЕГИСТРАЦИЯ КОМАНД ====================

async def chest_game(update: Update, context: ContextTypes.DEFAULT_TYPE):
    user = update.effective_user
    user_data = db.get_user(user.id)
    
    if user_data.get('banned', False):
        await update.message.reply_text("袙褘 蟹邪斜邪薪械薪褘 懈 薪械 屑芯卸械褌械 懈谐褉邪褌褜")
        return
    
    if len(context.args) < 1:
        await update.message.reply_text("袠褋锌芯谢褜蟹芯胁邪薪懈械: '褋褍薪写褍泻 [褋褌邪胁泻邪]'")
        return
    
    try:
        bet = parse_bet(context.args[0], user_data['balance'])
    except:
        await update.message.reply_text("袧械胁械褉薪褘泄 褎芯褉屑邪褌 褋褌邪胁泻懈")
        return
    
    if bet <= 0:
        await update.message.reply_text("小褌邪胁泻邪 写芯谢卸薪邪 斜褘褌褜 锌芯谢芯卸懈褌械谢褜薪芯泄")
        return
    
    if user_data['balance'] < bet:
        await update.message.reply_text("袧械写芯褋褌邪褌芯褔薪芯 褋褉械写褋褌胁")
        return
    
    user_data['balance'] -= bet
    db.update_user(user.id, user_data)
    
    winning_key = random.randint(0, 2)
    
    game_data = {
        'type': 'chest',
        'bet': bet,
        'winning_key': winning_key,
        'multiplier': 3.5
    }
    
    user_data['active_game'] = game_data
    db.update_user(user.id, user_data)
    
    keyboard = [
        [InlineKeyboardButton("馃棟锔� 袣谢褞褔 1", callback_data="chest_0"),
         InlineKeyboardButton("馃棟锔� 袣谢褞褔 2", callback_data="chest_1"),
         InlineKeyboardButton("馃棟锔� 袣谢褞褔 3", callback_data="chest_2")]
    ]
    
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    await update.message.reply_text(
        f"馃棟锔� 袠谐褉邪 胁 褋褍薪写褍泻\n\n"
        f"馃挵 小褌邪胁泻邪: {format_number(bet)} Vscoin\n"
        f"馃幆 袦薪芯卸懈褌械谢褜: x{game_data['multiplier']}\n"
        f"馃挵 袩芯褌械薪褑懈邪谢褜薪褘泄 胁褘懈谐褉褘褕: {format_number(int(bet * game_data['multiplier']))} Vscoin\n\n"
        f"袙褘斜械褉懈褌械 泻谢褞褔:",
        reply_markup=reply_markup
    )

async def chest_callback(update: Update, context: ContextTypes.DEFAULT_TYPE):
    query = update.callback_query
    user = query.from_user
    user_data = db.get_user(user.id)
    
    if not user_data.get('active_game') or user_data['active_game'].get('type') != 'chest':
        await query.answer("校 胁邪褋 薪械褌 邪泻褌懈胁薪芯泄 懈谐褉褘")
        return
    
    game_data = user_data['active_game']
    
    selected_key = int(query.data.split('_')[1])
    
    if selected_key == game_data['winning_key']:
        win_amount = int(game_data['bet'] * game_data['multiplier'])
        user_data['balance'] += win_amount
        user_data['games_played'] += 1
        user_data['wins'] += 1
        user_data['won_amount'] += win_amount
        
        animation_msg = await query.message.reply_text("馃攼 袨褌泻褉褘胁邪械屑 褋褍薪写褍泻...")
        await asyncio.sleep(2)
        
        await context.bot.delete_message(
            chat_id=query.message.chat_id, 
            message_id=animation_msg.message_id
        )
        
        await query.edit_message_text(
            f"馃攼 {user.full_name}, 袙褘 褍褋锌械褕薪芯 芯褌谐邪写邪谢懈 泻谢褞褔!\n\n"
            f"馃挵 袙邪褕 胁褘懈谐褉褘褕: {format_number(win_amount)} Vscoin\n"
            f"馃挵 袧芯胁褘泄 斜邪谢邪薪褋: {format_number(user_data['balance'])} Vscoin"
        )
    else:
        user_data['games_played'] += 1
        user_data['losses'] += 1
        user_data['lost_amount'] += game_data['bet']
        
        animation_msg = await query.message.reply_text("馃攼 袣谢褞褔 薪械 锌芯写褏芯写懈褌...")
        await asyncio.sleep(2)
        
        await context.bot.delete_message(
            chat_id=query.message.chat_id, 
            message_id=animation_msg.message_id
        )
        
        await query.edit_message_text(
            f"鉂� {user.full_name}, 褝褌芯褌 泻谢褞褔 薪械 锌芯写褏芯写懈褌 泻 褋褍薪写褍泻褍!\n\n"
            f"馃捀 袩褉芯懈谐褉褘褕: {format_number(game_data['bet'])} Vscoin\n"
            f"馃挵 袧芯胁褘泄 斜邪谢邪薪褋: {format_number(user_data['balance'])} Vscoin"
        )
    
    user_data['active_game'] = None
    db.update_user(user.id, user_data)
    
    await query.answer()

# Генерация точки краша
def generate_crash_point():
    """Генерация точки краша - нормальные шансы для игры"""
    rand = random.random()  # Случайное число от 0 до 1
    
    if rand <= 0.73:  # 73% шанс на 1.0-2.0x (самые частые)
        return round(random.uniform(1.0, 2.0), 2)
    
    elif rand <= 0.85:  # 12% шанс на 2.0-3.0x
        return round(random.uniform(2.0, 3.0), 2)
    
    elif rand <= 0.92:  # 7% шанс на 3.0-5.0x
        return round(random.uniform(3.0, 5.0), 2)
    
    elif rand <= 0.96:  # 4% шанс на 5.0-10.0x
        return round(random.uniform(5.0, 10.0), 2)
    
    elif rand <= 0.98:  # 2% шанс на 10.0-20.0x
        return round(random.uniform(10.0, 20.0), 2)
    
    elif rand <= 0.99:  # 1% шанс на 20.0-50.0x
        return round(random.uniform(20.0, 50.0), 2)
    
    elif rand <= 0.995:  # 0.5% шанс на 50.0-100.0x
        return round(random.uniform(50.0, 100.0), 2)
    
    elif rand <= 0.998:  # 0.3% шанс на 100.0-200.0x
        return round(random.uniform(100.0, 200.0), 2)
    
    elif rand <= 0.999:  # 0.1% шанс на 200.0-500.0x
        return round(random.uniform(200.0, 500.0), 2)
    
    else:  # 0.1% шанс на 500.0-1000.0x (джекпот)
        return round(random.uniform(500.0, 1000.0), 2)

# ИЛИ более простой вариант, если нужен понятный баланс:

async def crash_game(update: Update, context: ContextTypes.DEFAULT_TYPE):
    user = update.effective_user
    user_data = db.get_user(user.id)
    
    # 袩褉芯胁械褉泻邪 斜邪薪邪
    if user_data.get('banned', False):
        await update.message.reply_text("鉂� 袙褘 蟹邪斜邪薪械薪褘!")
        return
    
    # 袩褉芯胁械褉泻邪 邪褉谐褍屑械薪褌芯胁
    if len(context.args) < 1:
        help_text = (
            "馃殌 <b>袠袚袪袗 袣袪袗楔</b>\n\n"
            "袪邪泻械褌邪 胁蟹谢械褌邪械褌 懈 锌邪写邪械褌 薪邪 褋谢褍褔邪泄薪芯屑 屑薪芯卸懈褌械谢械\n"
            "袙褘 胁褘懈谐褉褘胁邪械褌械, 械褋谢懈 芯薪邪 写芯谢械褌械谢邪 写芯 胁邪褕械谐芯 屑薪芯卸懈褌械谢褟\n\n"
            "<b>肖芯褉屑邪褌:</b> <code>/泻褉邪褕 [褋褌邪胁泻邪] [屑薪芯卸懈褌械谢褜]</code>\n"
            "<b>袩褉懈屑械褉褘:</b>\n"
            "<code>/泻褉邪褕 100 2</code> - 褋褌邪胁泻邪 100, 胁褘懈谐褉褘褕 械褋谢懈 褉邪泻械褌邪 写芯谢械褌械谢邪 写芯 x2\n"
            "<code>/泻褉邪褕 1泻 5</code> - 褋褌邪胁泻邪 1000, 胁褘懈谐褉褘褕 械褋谢懈 褉邪泻械褌邪 写芯谢械褌械谢邪 写芯 x5\n"
            "<code>/泻褉邪褕 10泻 10</code> - 褋褌邪胁泻邪 10000, 胁褘懈谐褉褘褕 械褋谢懈 褉邪泻械褌邪 写芯谢械褌械谢邪 写芯 x10\n\n"
            "<b>袦邪泻褋懈屑邪谢褜薪褘泄 屑薪芯卸懈褌械谢褜:</b> x100,000\n"
            "<b>楔邪薪褋褘:</b> 1-2x (40%) | 2-5x (25%) | 5-10x (15%) | 10-30x (10%) | 30-100x (8%) | 100-1000x (1.9%) | 1000-100泻x (0.1%)"
        )
        await update.message.reply_text(help_text, parse_mode='HTML')
        return
    
    try:
        # 袩邪褉褋懈屑 褋褌邪胁泻褍
        bet_arg = context.args[0].lower()
        bet = parse_bet(bet_arg, user_data['balance'])
        
        if bet <= 0:
            await update.message.reply_text("鉂� 小褌邪胁泻邪 写芯谢卸薪邪 斜褘褌褜 斜芯谢褜褕械 0!")
            return
            
        if user_data['balance'] < bet:
            await update.message.reply_text(f"鉂� 袧械写芯褋褌邪褌芯褔薪芯 褋褉械写褋褌胁! 袛芯褋褌褍锌薪芯: {format_number(user_data['balance'])}")
            return
    
    except Exception as e:
        await update.message.reply_text("鉂� 袧械胁械褉薪褘泄 褎芯褉屑邪褌 褋褌邪胁泻懈!")
        return
    
    # 袩邪褉褋懈屑 屑薪芯卸懈褌械谢褜
    target_multiplier = 1.0
    
    if len(context.args) >= 2:
        try:
            mult_arg = context.args[1].lower()
            
            if '泻' in mult_arg:
                target_multiplier = float(mult_arg.replace('泻', '')) * 1000
            elif 'x' in mult_arg:
                target_multiplier = float(mult_arg.replace('x', ''))
            else:
                target_multiplier = float(mult_arg)
            
            if target_multiplier < 1.01 or target_multiplier > 100000:
                await update.message.reply_text("鉂� 袦薪芯卸懈褌械谢褜 写芯谢卸械薪 斜褘褌褜 芯褌 1.01 写芯 100,000")
                return
                
        except:
            await update.message.reply_text("鉂� 袧械胁械褉薪褘泄 褎芯褉屑邪褌 屑薪芯卸懈褌械谢褟! 袩褉懈屑械褉: /泻褉邪褕 100 5")
            return
    else:
        await update.message.reply_text("鉂� 校泻邪卸懈褌械 屑薪芯卸懈褌械谢褜! 袩褉懈屑械褉: /泻褉邪褕 100 5")
        return
    
    # 小锌懈褋褘胁邪械屑 褋褌邪胁泻褍
    user_data['balance'] -= bet
    db.update_user(user.id, user_data)
    
    # 袨褌锌褉邪胁谢褟械屑 褋芯芯斜褖械薪懈械 芯 蟹邪锌褍褋泻械
    launch_msg = await update.message.reply_text(
        f"馃殌 <b>{user.full_name}</b> 蟹邪锌褍褋泻邪械褌 褉邪泻械褌褍...\n"
        f"小褌邪胁泻邪: {format_number(bet)}\n"
        f"笑械谢褜: x{target_multiplier:.2f}",
        parse_mode='HTML'
    )
    
    # 袟邪写械褉卸泻邪
    await asyncio.sleep(2)
    
    # 袚械薪械褉懈褉褍械屑 褌芯褔泻褍 泻褉邪褕邪
    crash_point = generate_crash_point()
    
    # 袨锌褉械写械谢褟械屑 褉械蟹褍谢褜褌邪褌
    if crash_point >= target_multiplier:
        # 袙蝎袠袚袪蝎楔
        win_amount = int(bet * target_multiplier)
        profit = win_amount - bet
        
        # 袧邪褔懈褋谢褟械屑 胁褘懈谐褉褘褕
        user_data['balance'] += win_amount
        user_data['games_played'] += 1
        user_data['wins'] += 1
        user_data['won_amount'] += profit
        db.update_user(user.id, user_data)
        
        # 肖芯褉屑懈褉褍械屑 褋芯芯斜褖械薪懈械 芯 胁褘懈谐褉褘褕械
        result_text = (
            f"<b>{user.full_name}</b>\n"
            f"馃殌 袪邪泻械褌邪 芯褋褌邪薪芯胁懈谢邪褋褜 薪邪 x{crash_point:.2f} 馃搱\n"
            f"路路路路路路路路路路路路路路路路路路路路路\n"
            f"鉁� 孝褘 胁褘懈谐褉邪谢! 孝胁芯泄 胁褘懈谐褉褘褕 褋芯褋褌邪胁懈谢 {format_number(win_amount)}"
        )
        
        if profit > 0:
            result_text += f"\n馃挼 袩褉懈斜褘谢褜: {format_number(profit)}"
            
        if target_multiplier >= 10:
            result_text += f"\n\n馃帀 <b>袘袨袥鞋楔袨袡 袙蝎袠袚袪蝎楔!</b>"
            
    else:
        # 袩袪袨袠袚袪蝎楔
        user_data['games_played'] += 1
        user_data['losses'] += 1
        user_data['lost_amount'] += bet
        db.update_user(user.id, user_data)
        
        # 肖芯褉屑懈褉褍械屑 褋芯芯斜褖械薪懈械 芯 锌褉芯懈谐褉褘褕械
        result_text = (
            f"<b>{user.full_name}</b>\n"
            f"馃殌 袪邪泻械褌邪 褍锌邪谢邪 薪邪 x{crash_point:.2f} 馃搲\n"
            f"路路路路路路路路路路路路路路路路路路路路路\n"
            f"鉂� 孝褘 锌褉芯懈谐褉邪谢 {format_number(bet)}"
        )
        
        result_text += f"\n馃幆 笑械谢褜 斜褘谢邪: x{target_multiplier:.2f}"
        
        if crash_point < 1.5:
            result_text += f"\n\n馃槥 袩芯褔褌懈 胁蟹谢械褌械谢邪..."
    
    # 校写邪谢褟械屑 褋芯芯斜褖械薪懈械 芯 蟹邪锌褍褋泻械
    try:
        await context.bot.delete_message(
            chat_id=update.message.chat_id,
            message_id=launch_msg.message_id
        )
    except:
        pass
    
    # 袨褌锌褉邪胁谢褟械屑 褎懈薪邪谢褜薪褘泄 褉械蟹褍谢褜褌邪褌
    await update.message.reply_text(result_text, parse_mode='HTML')

   
    
    
# ... (胁械褋褜 锌褉械写褘写褍褖懈泄 泻芯写 写芯 邪写屑懈薪-锌邪薪械谢懈 芯褋褌邪褢褌褋褟 斜械蟹 懈蟹屑械薪械薪懈泄) ...

# ==================== 袗袛袦袠袧 袩袗袧袝袥鞋 ====================

# ============ 小袠小孝袝袦袗 啸袝袥袩袝袪袨袙 ============

# 袨褌写械谢褜薪褘械 褎褍薪泻褑懈懈 写谢褟 泻邪卸写芯泄 泻芯屑邪薪写褘
async def helper1_command(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """袧邪蟹薪邪褔懈褌褜 锌芯屑芯褖薪懈泻邪 1 褉邪薪谐邪"""
    await set_helper_rank_func(update, context, 1)

async def helper2_command(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """袧邪蟹薪邪褔懈褌褜 锌芯屑芯褖薪懈泻邪 2 褉邪薪谐邪"""
    await set_helper_rank_func(update, context, 2)

async def helper3_command(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """袧邪蟹薪邪褔懈褌褜 锌芯屑芯褖薪懈泻邪 3 褉邪薪谐邪"""
    await set_helper_rank_func(update, context, 3)

async def remove_helper_command(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """小薪褟褌褜 锌褉邪胁邪 锌芯屑芯褖薪懈泻邪"""
    await set_helper_rank_func(update, context, 0)

async def set_helper_rank_func(update: Update, context: ContextTypes.DEFAULT_TYPE, rank: int):
    """袨斜褖邪褟 褎褍薪泻褑懈褟 写谢褟 褍褋褌邪薪芯胁泻懈 褉邪薪谐邪"""
    user = update.effective_user
    user_data = db.get_user(user.id)
    
    if not user_data.get('is_admin', False):
        await update.message.reply_text("鉂� 孝芯谢褜泻芯 邪写屑懈薪懈褋褌褉邪褌芯褉褘 屑芯谐褍褌 懈褋锌芯谢褜蟹芯胁邪褌褜 褝褌褍 泻芯屑邪薪写褍")
        return
    
    if not context.args:
        await update.message.reply_text(f"鉂� 袠褋锌芯谢褜蟹芯胁邪薪懈械: /褏械谢锌械褉{rank if rank > 0 else '褋薪褟褌褜'} @username")
        return
    
    target_username = context.args[0].replace('@', '')
    
    # 袩芯懈褋泻 锌芯谢褜蟹芯胁邪褌械谢褟
    target_id = None
    target_name = ""
    
    # 小薪邪褔邪谢邪 懈褖械屑 锌芯 username
    for uid, data in db.data.items():
        if data.get('username', '').lower() == target_username.lower():
            target_id = int(uid)
            target_name = data.get('username', '袩芯谢褜蟹芯胁邪褌械谢褜')
            break
    
    # 袝褋谢懈 薪械 薪邪褕谢懈, 锌褉芯斜褍械屑 泻邪泻 ID
    if not target_id and target_username.isdigit():
        target_id = int(target_username)
        if str(target_id) in db.data:
            target_name = db.data[str(target_id)].get('username', '袩芯谢褜蟹芯胁邪褌械谢褜')
    
    if not target_id:
        await update.message.reply_text("鉂� 袩芯谢褜蟹芯胁邪褌械谢褜 薪械 薪邪泄写械薪")
        return
    
    target_data = db.get_user(target_id)
    
    # 袩褉芯胁械褉褟械屑, 薪械 锌褘褌邪械屑褋褟 谢懈 薪邪蟹薪邪褔懈褌褜 邪写屑懈薪邪
    if target_data.get('is_admin', False):
        await update.message.reply_text("鉂� 袧械谢褜蟹褟 懈蟹屑械薪懈褌褜 褉邪薪谐 邪写屑懈薪懈褋褌褉邪褌芯褉邪")
        return
    
    if rank == 0:
        # 小薪褟褌懈械 锌褉邪胁
        old_rank = target_data.get('helper_rank', 0)
        db.set_helper_rank(target_id, 0)
        
        # 袥芯谐懈褉褍械屑
        db.log_helper_action(
            user.id,
            "小薪褟褌懈械 锌褉邪胁 锌芯屑芯褖薪懈泻邪",
            f"小薪褟谢 锌褉邪胁邪 褍 {target_name} (斜褘谢 褉邪薪谐 {old_rank})"
        )
        
        await update.message.reply_text(f"鉁� 小 {target_name} 褋薪褟褌褘 锌褉邪胁邪 锌芯屑芯褖薪懈泻邪")
        
        # 校胁械写芯屑谢褟械屑 锌芯谢褜蟹芯胁邪褌械谢褟
        try:
            await context.bot.send_message(
                chat_id=target_id,
                text=f"鈩癸笍 <b>袙邪褕懈 锌褉邪胁邪 锌芯屑芯褖薪懈泻邪 褋薪褟褌褘</b>\n\n"
                     f"袗写屑懈薪懈褋褌褉邪褌芯褉 {user.full_name} 褋薪褟谢 褋 胁邪褋 锌褉邪胁邪 锌芯屑芯褖薪懈泻邪.",
                parse_mode=ParseMode.HTML
            )
        except:
            pass
    else:
        # 袧邪蟹薪邪褔械薪懈械 锌芯屑芯褖薪懈泻邪
        old_rank = target_data.get('helper_rank', 0)
        db.set_helper_rank(target_id, rank)
        rank_name = config.HELPER_RANKS[rank]["name"]
        
        # 袥芯谐懈褉褍械屑
        db.log_helper_action(
            user.id,
            "袧邪蟹薪邪褔械薪懈械 锌芯屑芯褖薪懈泻邪",
            f"袧邪蟹薪邪褔懈谢 {target_name} 薪邪 褉邪薪谐 {rank} ({rank_name})"
        )
        
        await update.message.reply_text(f"鉁� {target_name} 薪邪蟹薪邪褔械薪 {rank_name}")
        
        # 校胁械写芯屑谢褟械屑 锌芯谢褜蟹芯胁邪褌械谢褟
        try:
            rank_permissions = config.HELPER_RANKS[rank].get('permissions', [])
            permissions_text = "\n".join([f"鈥� {p}" for p in rank_permissions])
            
            await context.bot.send_message(
                chat_id=target_id,
                text=f"馃帠 <b>袩芯蟹写褉邪胁谢褟械屑! 袙邪屑 薪邪蟹薪邪褔械薪 薪芯胁褘泄 褋褌邪褌褍褋!</b>\n\n"
                     f"馃弳 袧芯胁褘泄 褉邪薪谐: {rank_name}\n"
                     f"馃懁 袧邪蟹薪邪褔懈谢: {user.full_name}\n\n"
                     f"馃搵 <b>袙邪褕懈 锌褉邪胁邪:</b>\n{permissions_text}\n\n"
                     f"袠褋锌芯谢褜蟹褍泄褌械 泻芯屑邪薪写褍 /helper 写谢褟 写芯褋褌褍锌邪 泻 锌邪薪械谢懈 锌芯屑芯褖薪懈泻邪.",
                parse_mode=ParseMode.HTML
            )
        except:
            pass

# ==================== 袩袨袥袧袗携 小袠小孝袝袦袗 啸袝袥袩袝袪 袩袗袧袝袥袠 ====================

# ==================== 袩袨袥袧蝎袡 袣袨袛 袩袗袧袝袥袠 啸袝袥袩袝袪袗 ====================

async def helper_command(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """袣芯屑邪薪写邪 /helper - 锌邪薪械谢褜 褏械谢锌械褉邪"""
    user = update.effective_user
    user_data = db.get_user(user.id)
    
    # 袩褉芯胁械褉褟械屑, 褟胁谢褟械褌褋褟 谢懈 褏械谢锌械褉芯屑
    helper_rank = user_data.get('helper_rank', 0)
    is_admin = user_data.get('is_admin', False)
    
    if helper_rank == 0 and not is_admin:
        await update.message.reply_text("鉂� 校 胁邪褋 薪械褌 写芯褋褌褍锌邪 泻 锌邪薪械谢懈 褏械谢锌械褉芯胁")
        return
    
    # 袩芯谢褍褔邪械屑 泻芯谢懈褔械褋褌胁芯 胁褘谐芯胁芯褉芯胁
    warnings = user_data.get('helper_warnings', 0)
    
    # 袨锌褉械写械谢褟械屑 褉邪薪谐
    rank_names = {
        1: "袦谢邪写褕懈泄 啸械谢锌械褉",
        2: "啸械谢锌械褉", 
        3: "小褌邪褉褕懈泄 啸械谢锌械褉",
        4: "袣褍褉邪褌芯褉 啸械谢锌械褉芯胁"
    }
    
    rank_name = rank_names.get(helper_rank, "袠谐褉芯泻")
    
    # 袝褋谢懈 邪写屑懈薪, 锌芯泻邪蟹褘胁邪械屑 泻邪泻 泻褍褉邪褌芯褉
    if is_admin:
        rank_name = "袗写屑懈薪懈褋褌褉邪褌芯褉"
    
    # 肖芯褉屑懈褉褍械屑 褌械泻褋褌
    helper_text = (
        f"馃洝 <b>袩袗袧袝袥鞋 啸袝袥袩袝袪袗</b>\n\n"
        f"馃懁 <b>袧懈泻:</b> {user.full_name}\n"
        f"馃啍 <b>ID:</b> {user.id}\n"
        f"猸� <b>袪邪薪谐:</b> {rank_name}\n"
        f"鈿狅笍 <b>袙褘谐芯胁芯褉褘:</b> {warnings}/3\n\n"
        f"馃搳 <b>小褌邪褌懈褋褌懈泻邪 斜芯褌邪:</b>\n"
    )
    
    # 袩芯谢褍褔邪械屑 褋褌邪褌懈褋褌懈泻褍
    stats = db.get_statistics()
    helper_text += f"馃懃 袠谐褉芯泻芯胁: {stats['total_users']}\n"
    helper_text += f"馃挵 袨斜褖懈泄 斜邪谢邪薪褋: {format_number(stats['total_balance'])} Vscoin\n"
    helper_text += f"馃幃 袙褋械谐芯 懈谐褉: {stats['total_games']}\n"
    helper_text += f"馃洝 啸械谢锌械褉芯胁: {stats['helpers']}\n"
    helper_text += f"馃毇 袟邪斜邪薪械薪芯: {stats['banned']}\n"
    
    if helper_rank >= 2 or is_admin:
        helper_text += f"馃摑 袨卸懈写邪械褌 斜邪薪芯胁: {stats['pending_bans']}\n"
        helper_text += f"馃挸 袨卸懈写邪械褌 泻褉械写懈褌芯胁: {stats['pending_credits']}\n"
    
    helper_text += f"\n馃搮 <i>袨斜薪芯胁谢械薪芯: {datetime.datetime.now().strftime('%d.%m.%Y %H:%M')}</i>"
    
    # 小芯蟹写邪械屑 泻谢邪胁懈邪褌褍褉褍 胁 蟹邪胁懈褋懈屑芯褋褌懈 芯褌 褉邪薪谐邪
    keyboard = []
    
    # 袛谢褟 袦谢邪写褕械谐芯 啸械谢锌械褉邪 (1 褉邪薪谐)
    if helper_rank == 1:
        keyboard.append([InlineKeyboardButton("馃摑 袟邪褟胁泻邪 薪邪 斜邪薪", callback_data="helper_ban_request")])
        keyboard.append([InlineKeyboardButton("馃搳 小褌邪褌懈褋褌懈泻邪 斜芯褌邪", callback_data="helper_stats")])
    
    # 袛谢褟 啸械谢锌械褉邪 (2 褉邪薪谐) - 袙小袝 褔褌芯 褍 1 褉邪薪谐邪 + 薪芯胁褘械 褎褍薪泻褑懈懈
    elif helper_rank >= 2 or is_admin:
        keyboard.append([InlineKeyboardButton("馃摑 袟邪褟胁泻懈 薪邪 斜邪薪", callback_data="helper_view_ban_requests")])
        keyboard.append([InlineKeyboardButton("馃毇 袘邪薪 锌芯谢褜蟹芯胁邪褌械谢褟", callback_data="helper_ban_user")])
        keyboard.append([InlineKeyboardButton("鉁� 袪邪蟹斜邪薪 锌芯谢褜蟹芯胁邪褌械谢褟", callback_data="helper_unban_user")])
        keyboard.append([InlineKeyboardButton("馃搳 小褌邪褌懈褋褌懈泻邪 斜芯褌邪", callback_data="helper_stats")])
        keyboard.append([InlineKeyboardButton("馃挸 袟邪褟胁泻懈 薪邪 泻褉械写懈褌", callback_data="helper_credit_requests")])
    
    # 袛谢褟 小褌邪褉褕械谐芯 啸械谢锌械褉邪 (3 褉邪薪谐) - 袙小袝 褔褌芯 褍 2 褉邪薪谐邪 + 薪芯胁褘械 褎褍薪泻褑懈懈
    if helper_rank >= 3 or is_admin:
        keyboard.append([InlineKeyboardButton("馃帿 小芯蟹写邪褌褜 锌褉芯屑芯泻芯写", callback_data="helper_create_promo")])
    
    # 袛谢褟 袣褍褉邪褌芯褉邪 啸械谢锌械褉芯胁 (4 褉邪薪谐) 懈 袗写屑懈薪邪 - 袙小袝 褔褌芯 褍 3 褉邪薪谐邪 + 薪芯胁褘械 褎褍薪泻褑懈懈
    if helper_rank >= 4 or is_admin:
        keyboard.append([InlineKeyboardButton("馃懃 校锌褉邪胁谢械薪懈械 褏械谢锌械褉邪屑懈", callback_data="helper_manage_helpers")])
    
    keyboard.append([InlineKeyboardButton("鉂� 袟邪泻褉褘褌褜", callback_data="helper_close")])
    
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    await update.message.reply_text(
        helper_text,
        parse_mode=ParseMode.HTML,
        reply_markup=reply_markup
    )

async def helper_callback(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """袨斜褉邪斜芯褌褔懈泻 泻薪芯锌芯泻 锌邪薪械谢懈 褏械谢锌械褉邪"""
    query = update.callback_query
    user = query.from_user
    user_data = db.get_user(user.id)
    
    helper_rank = user_data.get('helper_rank', 0)
    is_admin = user_data.get('is_admin', False)
    data = query.data
    
    await query.answer()
    
    if data == "helper_close":
        await query.message.delete()
        return
    
    # 袟袗携袙袣袗 袧袗 袘袗袧 (1 褉邪薪谐)
    if data == "helper_ban_request":
        if helper_rank < 1 and not is_admin:
            await query.answer("鉂� 校 胁邪褋 薪械写芯褋褌邪褌芯褔薪芯 锌褉邪胁")
            return
        
        context.user_data['awaiting_ban_request'] = True
        context.user_data['ban_request_type'] = 'request'
        context.user_data['ban_user_id'] = user.id
        
        await query.edit_message_text(
            "馃摑 <b>袟袗携袙袣袗 袧袗 袘袗袧</b>\n\n"
            "袟邪锌芯谢薪懈褌械 锌芯 褎芯褉屑械:\n"
            "<code>@username/ID 泻芯谢懈褔械褋褌胁芯_写薪械泄 锌褉懈褔懈薪邪</code>\n\n"
            "<b>袩褉懈屑械褉褘:</b>\n"
            "<code>@username 7 小锌邪屑</code>\n"
            "<code>123456789 3 袨褋泻芯褉斜谢械薪懈械</code>\n\n"
            "袨褌锌褉邪胁褜褌械 写邪薪薪褘械 胁 褝褌芯屑 褋芯芯斜褖械薪懈懈:",
            parse_mode=ParseMode.HTML
        )
        return
    
    # 袩袪袨小袦袨孝袪 袟袗携袙袨袣 袧袗 袘袗袧 (2+ 褉邪薪谐)
    elif data == "helper_view_ban_requests":
        if helper_rank < 2 and not is_admin:
            await query.answer("鉂� 校 胁邪褋 薪械写芯褋褌邪褌芯褔薪芯 锌褉邪胁")
            return
        
        pending_requests = db.get_pending_ban_requests()
        
        if not pending_requests:
            await query.edit_message_text(
                "馃摑 <b>袟袗携袙袣袠 袧袗 袘袗袧</b>\n\n"
                "袧械褌 芯卸懈写邪褞褖懈褏 蟹邪褟胁芯泻 薪邪 斜邪薪 鉁�",
                parse_mode=ParseMode.HTML
            )
            return
        
        # 袩芯泻邪蟹褘胁邪械屑 锌械褉胁褍褞 蟹邪褟胁泻褍
        request = pending_requests[0]
        
        request_text = (
            f"馃搵 <b>袟袗携袙袣袗 #{request['id']}</b>\n\n"
            f"馃懁 <b>袨褌:</b> {request['requester_name']}\n"
            f"馃啍 <b>ID 芯褌锌褉邪胁懈褌械谢褟:</b> {request['requester_id']}\n\n"
            f"馃幆 <b>笑械谢褜:</b> {request['target_name']}\n"
            f"馃啍 <b>ID 褑械谢懈:</b> {request['target_id']}\n\n"
            f"鈴� <b>小褉芯泻:</b> {request['days']} 写薪械泄\n"
            f"馃摑 <b>袩褉懈褔懈薪邪:</b> {request['reason']}\n\n"
            f"馃搮 <b>小芯蟹写邪薪邪:</b> {request['created_at']}"
        )
        
        keyboard = [
            [
                InlineKeyboardButton("鉁� 袨写芯斜褉懈褌褜", callback_data=f"helper_approve_ban_{request['id']}"),
                InlineKeyboardButton("鉂� 袨褌泻谢芯薪懈褌褜", callback_data=f"helper_reject_ban_{request['id']}")
            ],
            [InlineKeyboardButton("馃搵 小谢械写褍褞褖邪褟", callback_data="helper_next_ban_request_1")],
            [InlineKeyboardButton("馃敊 袧邪蟹邪写", callback_data="helper_back")]
        ]
        
        reply_markup = InlineKeyboardMarkup(keyboard)
        
        await query.edit_message_text(
            request_text,
            parse_mode=ParseMode.HTML,
            reply_markup=reply_markup
        )
        return
    
    # 袘袗袧 袩袨袥鞋袟袨袙袗孝袝袥携 (2+ 褉邪薪谐)
    elif data == "helper_ban_user":
        if helper_rank < 2 and not is_admin:
            await query.answer("鉂� 校 胁邪褋 薪械写芯褋褌邪褌芯褔薪芯 锌褉邪胁")
            return
        
        context.user_data['awaiting_ban_request'] = True
        context.user_data['ban_request_type'] = 'direct'
        context.user_data['ban_user_id'] = user.id
        
        await query.edit_message_text(
            "馃毇 <b>袘袗袧 袩袨袥鞋袟袨袙袗孝袝袥携</b>\n\n"
            "袟邪锌芯谢薪懈褌械 锌芯 褎芯褉屑械:\n"
            "<code>@username/ID 泻芯谢懈褔械褋褌胁芯_写薪械泄 锌褉懈褔懈薪邪</code>\n\n"
            "<b>袩褉懈屑械褉褘:</b>\n"
            "<code>@username 7 小锌邪屑</code>\n"
            "<code>123456789 3 袨褋泻芯褉斜谢械薪懈械</code>\n\n"
            "袨褌锌褉邪胁褜褌械 写邪薪薪褘械 胁 褝褌芯屑 褋芯芯斜褖械薪懈懈:",
            parse_mode=ParseMode.HTML
        )
        return
    
    # 袪袗袟袘袗袧 袩袨袥鞋袟袨袙袗孝袝袥携 (2+ 褉邪薪谐)
    elif data == "helper_unban_user":
        if helper_rank < 2 and not is_admin:
            await query.answer("鉂� 校 胁邪褋 薪械写芯褋褌邪褌芯褔薪芯 锌褉邪胁")
            return
        
        context.user_data['awaiting_unban'] = True
        context.user_data['unban_user_id'] = user.id
        
        await query.edit_message_text(
            "鉁� <b>袪袗袟袘袗袧 袩袨袥鞋袟袨袙袗孝袝袥携</b>\n\n"
            "袙胁械写懈褌械 username 懈谢懈 ID 锌芯谢褜蟹芯胁邪褌械谢褟:\n"
            "<code>@username</code> 懈谢懈 <code>ID</code>\n\n"
            "袨褌锌褉邪胁褜褌械 胁 褝褌芯屑 褋芯芯斜褖械薪懈懈:",
            parse_mode=ParseMode.HTML
        )
        return
    
    # 小孝袗孝袠小孝袠袣袗 袘袨孝袗
    elif data == "helper_stats":
        stats = db.get_statistics()
        stats_text = (
            "馃搳 <b>小孝袗孝袠小孝袠袣袗 袘袨孝袗</b>\n\n"
            f"馃懃 <b>袙褋械谐芯 锌芯谢褜蟹芯胁邪褌械谢械泄:</b> {stats['total_users']}\n"
            f"馃挵 <b>袨斜褖懈泄 斜邪谢邪薪褋:</b> {format_number(stats['total_balance'])} Vscoin\n"
            f"馃幃 <b>袙褋械谐芯 懈谐褉:</b> {stats['total_games']}\n"
            f"馃洝 <b>啸械谢锌械褉芯胁:</b> {stats['helpers']}\n"
            f"馃毇 <b>袟邪斜邪薪械薪芯:</b> {stats['banned']}\n"
            f"馃摑 <b>袨卸懈写邪械褌 斜邪薪芯胁:</b> {stats['pending_bans']}\n"
            f"馃挸 <b>袨卸懈写邪械褌 泻褉械写懈褌芯胁:</b> {stats['pending_credits']}\n\n"
            f"馃搮 <i>{datetime.datetime.now().strftime('%d.%m.%Y %H:%M')}</i>"
        )
        
        keyboard = [[InlineKeyboardButton("馃敊 袧邪蟹邪写", callback_data="helper_back")]]
        reply_markup = InlineKeyboardMarkup(keyboard)
        
        await query.edit_message_text(stats_text, parse_mode=ParseMode.HTML, reply_markup=reply_markup)
        return
    
    # 袟袗携袙袣袠 袧袗 袣袪袝袛袠孝 (2+ 褉邪薪谐) - 袧袨袙蝎袡 袠袧孝袝袪肖袝袡小
    elif data == "helper_credit_requests":
        if helper_rank < 2 and not is_admin:
            await query.answer("鉂� 校 胁邪褋 薪械写芯褋褌邪褌芯褔薪芯 锌褉邪胁")
            return
        
        await helper_credit_requests_ui(query, context, page=0)
        return
    
    # 小袨袟袛袗袧袠袝 袩袪袨袦袨袣袨袛袗 (3+ 褉邪薪谐)
    elif data == "helper_create_promo":
        if helper_rank < 3 and not is_admin:
            await query.answer("鉂� 校 胁邪褋 薪械写芯褋褌邪褌芯褔薪芯 锌褉邪胁")
            return
        
        context.user_data['awaiting_promo'] = True
        context.user_data['promo_user_id'] = user.id
        
        await query.edit_message_text(
            "馃帿 <b>小袨袟袛袗袧袠袝 袩袪袨袦袨袣袨袛袗</b>\n\n"
            "袟邪锌芯谢薪懈褌械 锌芯 褎芯褉屑械:\n"
            "<code>袣袨袛 小校袦袦袗 袣袨袥袠效袝小孝袙袨_袗袣孝袠袙袗笑袠袡</code>\n\n"
            "<b>袩褉懈屑械褉褘:</b>\n"
            "<code>SUMMER2024 1000 50</code>\n"
            "<code>WELCOME 5000 1</code>\n\n"
            "袨褌锌褉邪胁褜褌械 胁 褝褌芯屑 褋芯芯斜褖械薪懈懈:",
            parse_mode=ParseMode.HTML
        )
        return
    
    # 校袩袪袗袙袥袝袧袠袝 啸袝袥袩袝袪袗袦袠 (4+ 褉邪薪谐 懈谢懈 邪写屑懈薪)
    elif data == "helper_manage_helpers":
        if helper_rank < 4 and not is_admin:
            await query.answer("鉂� 校 胁邪褋 薪械写芯褋褌邪褌芯褔薪芯 锌褉邪胁")
            return
        
        # 袩芯谢褍褔邪械屑 胁褋械褏 褏械谢锌械褉芯胁
        helpers = []
        for user_id, user_data_item in db.data.items():
            if user_data_item.get('helper_rank', 0) > 0:
                helpers.append({
                    'id': int(user_id),
                    'username': user_data_item.get('username', f'ID:{user_id}'),
                    'rank': user_data_item.get('helper_rank', 0),
                    'warnings': user_data_item.get('helper_warnings', 0)
                })
        
        if not helpers:
            await query.edit_message_text(
                "馃懃 <b>校袩袪袗袙袥袝袧袠袝 啸袝袥袩袝袪袗袦袠</b>\n\n"
                "袧械褌 邪泻褌懈胁薪褘褏 褏械谢锌械褉芯胁",
                parse_mode=ParseMode.HTML
            )
            return
        
        # 小芯蟹写邪械屑 泻薪芯锌泻懈 写谢褟 褏械谢锌械褉芯胁
        keyboard = []
        for helper in helpers[:10]:  # 袨谐褉邪薪懈褔懈胁邪械屑 10 泻薪芯锌泻邪屑懈
            rank_emoji = {1: "馃煝", 2: "馃煛", 3: "馃敶", 4: "馃憫"}.get(helper['rank'], "鈿�")
            warning_text = f" 鈿狅笍{helper['warnings']}" if helper['warnings'] > 0 else ""
            button_text = f"{rank_emoji} {helper['username']}{warning_text}"
            keyboard.append([InlineKeyboardButton(button_text, 
                callback_data=f"helper_manage_{helper['id']}")])
        
        keyboard.append([InlineKeyboardButton("馃敊 袧邪蟹邪写", callback_data="helper_back")])
        
        reply_markup = InlineKeyboardMarkup(keyboard)
        
        await query.edit_message_text(
            "馃懃 <b>校袩袪袗袙袥袝袧袠袝 啸袝袥袩袝袪袗袦袠</b>\n\n"
            "袙褘斜械褉懈褌械 褏械谢锌械褉邪 写谢褟 褍锌褉邪胁谢械薪懈褟:",
            parse_mode=ParseMode.HTML,
            reply_markup=reply_markup
        )
        return
    
    # 袧袗袟袗袛 袣 袩袗袧袝袥袠
    elif data == "helper_back":
        fake_update = Update(update.update_id, message=query.message)
        await helper_command(fake_update, context)
        return
    
    # 袨袛袨袘袪袝袧袠袝/袨孝袣袥袨袧袝袧袠袝 袟袗携袙袨袣
    elif data.startswith("helper_approve_ban_"):
        if helper_rank < 2 and not is_admin:
            await query.answer("鉂� 校 胁邪褋 薪械写芯褋褌邪褌芯褔薪芯 锌褉邪胁")
            return
        
        request_id = data.replace("helper_approve_ban_", "")
        
        if db.approve_ban_request(request_id, user.id):
            db.log_helper_action(
                user.id,
                'approve_ban',
                f'袨写芯斜褉懈谢 蟹邪褟胁泻褍 薪邪 斜邪薪 #{request_id}'
            )
            
            await query.edit_message_text(
                f"鉁� <b>袟袗携袙袣袗 袨袛袨袘袪袝袧袗</b>\n\n"
                f"袟邪褟胁泻邪 #{request_id} 褍褋锌械褕薪芯 芯写芯斜褉械薪邪.\n"
                f"袩芯谢褜蟹芯胁邪褌械谢褜 蟹邪斜邪薪械薪.",
                parse_mode=ParseMode.HTML
            )
        else:
            await query.edit_message_text("鉂� 袨褕懈斜泻邪: 蟹邪褟胁泻邪 薪械 薪邪泄写械薪邪")
        return
    
    elif data.startswith("helper_reject_ban_"):
        if helper_rank < 2 and not is_admin:
            await query.answer("鉂� 校 胁邪褋 薪械写芯褋褌邪褌芯褔薪芯 锌褉邪胁")
            return
        
        request_id = data.replace("helper_reject_ban_", "")
        
        if db.reject_ban_request(request_id, user.id):
            db.log_helper_action(
                user.id,
                'reject_ban',
                f'袨褌泻谢芯薪懈谢 蟹邪褟胁泻褍 薪邪 斜邪薪 #{request_id}'
            )
            
            await query.edit_message_text(
                f"鉂� <b>袟袗携袙袣袗 袨孝袣袥袨袧袝袧袗</b>\n\n"
                f"袟邪褟胁泻邪 #{request_id} 芯褌泻谢芯薪械薪邪.",
                parse_mode=ParseMode.HTML
            )
        else:
            await query.edit_message_text("鉂� 袨褕懈斜泻邪: 蟹邪褟胁泻邪 薪械 薪邪泄写械薪邪")
        return
    
    # 袩袪袨小袦袨孝袪 袣袨袧袣袪袝孝袧袨袡 袟袗携袙袣袠 袧袗 袣袪袝袛袠孝
    elif data.startswith("helper_view_credit_"):
        if helper_rank < 2 and not is_admin:
            await query.answer("鉂� 校 胁邪褋 薪械写芯褋褌邪褌芯褔薪芯 锌褉邪胁")
            return
        
        parts = data.split('_')
        user_id = int(parts[3])
        amount = int(parts[4])
        term = int(parts[5])
        
        # 袧邪褏芯写懈屑 蟹邪褟胁泻褍
        pending_credits = db.get_pending_credit_requests()
        credit_request = None
        
        for req in pending_credits:
            if (req['user_id'] == user_id and 
                req['credit_data']['amount'] == amount and
                req['credit_data']['term'] == term):
                credit_request = req
                break
        
        if not credit_request:
            await query.edit_message_text("鉂� 袟邪褟胁泻邪 薪械 薪邪泄写械薪邪 懈谢懈 褍卸械 芯斜褉邪斜芯褌邪薪邪")
            return
        
        user_data_req = credit_request['user_data']
        credit_data = credit_request['credit_data']
        
        # 袩芯谢薪邪褟 懈薪褎芯褉屑邪褑懈褟 芯 锌芯谢褜蟹芯胁邪褌械谢械
        user_stats = f"馃懁 <b>袩芯谢褜蟹芯胁邪褌械谢褜:</b> {user_data_req.get('username', '袘械蟹 懈屑械薪懈')}\n"
        user_stats += f"馃啍 <b>ID:</b> {user_id}\n"
        user_stats += f"馃挵 <b>袘邪谢邪薪褋:</b> {format_number(user_data_req.get('balance', 0))} Vscoin\n"
        user_stats += f"馃幃 <b>袠谐褉 褋褘谐褉邪薪芯:</b> {user_data_req.get('games_played', 0)}\n"
        user_stats += f"馃搮 <b>袪械谐懈褋褌褉邪褑懈褟:</b> {user_data_req.get('registration_date', '袧械懈蟹胁械褋褌薪芯')}\n\n"
        
        credit_info = f"馃挸 <b>袟袗携袙袣袗 袧袗 袣袪袝袛袠孝</b>\n\n"
        credit_info += user_stats
        credit_info += f"<b>小褍屑屑邪 泻褉械写懈褌邪:</b> {format_number(amount)} Vscoin\n"
        credit_info += f"<b>小褉芯泻:</b> {term} 写薪械泄\n"
        credit_info += f"<b>袩褉芯褑械薪褌薪邪褟 褋褌邪胁泻邪:</b> {credit_data['interest']}%\n"
        credit_info += f"<b>袣 胁芯蟹胁褉邪褌褍:</b> {format_number(int(amount * (1 + credit_data['interest']/100)))} Vscoin\n\n"
        credit_info += f"<b>袩芯写邪薪邪:</b> {credit_data['application_date']}"
        
        keyboard = [
            [
                InlineKeyboardButton("鉁� 袨写芯斜褉懈褌褜", 
                    callback_data=f"helper_approve_credit_{user_id}_{amount}_{term}"),
                InlineKeyboardButton("鉂� 袨褌泻谢芯薪懈褌褜", 
                    callback_data=f"helper_reject_credit_{user_id}_{amount}_{term}")
            ],
            [InlineKeyboardButton("馃敊 袣 褋锌懈褋泻褍", callback_data="helper_credit_requests")]
        ]
        
        reply_markup = InlineKeyboardMarkup(keyboard)
        
        await query.edit_message_text(credit_info, parse_mode=ParseMode.HTML, reply_markup=reply_markup)
        return
    
    # 袩袗袚袠袧袗笑袠携 袣袪袝袛袠孝袨袙
    elif data.startswith("helper_credits_page_"):
        if helper_rank < 2 and not is_admin:
            await query.answer("鉂� 校 胁邪褋 薪械写芯褋褌邪褌芯褔薪芯 锌褉邪胁")
            return
        
        page = int(data.split('_')[3])
        await helper_credit_requests_ui(query, context, page=page)
        return
    
    # 袨袛袨袘袪袝袧袠袝/袨孝袣袥袨袧袝袧袠袝 袣袪袝袛袠孝袨袙
    elif data.startswith("helper_approve_credit_"):
        if helper_rank < 2 and not is_admin:
            await query.answer("鉂� 校 胁邪褋 薪械写芯褋褌邪褌芯褔薪芯 锌褉邪胁")
            return
        
        parts = data.split('_')
        user_id = int(parts[3])
        amount = int(parts[4])
        term = int(parts[5])
        
        if db.approve_credit_request(user_id, amount, term, user.id):
            db.log_helper_action(
                user.id,
                'approve_credit',
                f'袨写芯斜褉懈谢 泻褉械写懈褌 {format_number(amount)} Vscoin 薪邪 {term} 写薪械泄 写谢褟 ID:{user_id}'
            )
            
            await query.edit_message_text(
                f"鉁� <b>袣袪袝袛袠孝 袨袛袨袘袪袝袧</b>\n\n"
                f"袣褉械写懈褌 {format_number(amount)} Vscoin 薪邪 {term} 写薪械泄 芯写芯斜褉械薪.\n"
                f"袛械薪褜谐懈 蟹邪褔懈褋谢械薪褘 薪邪 斜邪谢邪薪褋 锌芯谢褜蟹芯胁邪褌械谢褟.",
                parse_mode=ParseMode.HTML
            )
        else:
            await query.edit_message_text("鉂� 袨褕懈斜泻邪: 薪械 褍写邪谢芯褋褜 芯写芯斜褉懈褌褜 泻褉械写懈褌")
        return
    
    elif data.startswith("helper_reject_credit_"):
        if helper_rank < 2 and not is_admin:
            await query.answer("鉂� 校 胁邪褋 薪械写芯褋褌邪褌芯褔薪芯 锌褉邪胁")
            return
        
        parts = data.split('_')
        user_id = int(parts[3])
        amount = int(parts[4])
        term = int(parts[5])
        
        # 袧邪褏芯写懈屑 懈 褍写邪谢褟械屑 蟹邪褟胁泻褍
        user_data_req = db.get_user(user_id)
        if 'credits' in user_data_req:
            user_data_req['credits'] = [credit for credit in user_data_req['credits'] 
                                       if not (credit['amount'] == amount and 
                                               credit['term'] == term and 
                                               credit['status'] == 'pending')]
            db.update_user(user_id, user_data_req)
            
            db.log_helper_action(
                user.id,
                'reject_credit',
                f'袨褌泻谢芯薪懈谢 泻褉械写懈褌 {format_number(amount)} Vscoin 薪邪 {term} 写薪械泄 写谢褟 ID:{user_id}'
            )
            
            await query.edit_message_text(
                f"鉂� <b>袣袪袝袛袠孝 袨孝袣袥袨袧袝袧</b>\n\n"
                f"袣褉械写懈褌薪邪褟 蟹邪褟胁泻邪 芯褌泻谢芯薪械薪邪.",
                parse_mode=ParseMode.HTML
            )
        else:
            await query.edit_message_text("鉂� 袨褕懈斜泻邪: 蟹邪褟胁泻邪 薪械 薪邪泄写械薪邪")
        return
    
    # 校袩袪袗袙袥袝袧袠袝 袣袨袧袣袪袝孝袧蝎袦 啸袝袥袩袝袪袨袦
    elif data.startswith("helper_manage_"):
        if helper_rank < 4 and not is_admin:
            await query.answer("鉂� 校 胁邪褋 薪械写芯褋褌邪褌芯褔薪芯 锌褉邪胁")
            return
        
        target_id = int(data.replace("helper_manage_", ""))
        target_data = db.get_user(target_id)
        
        rank_names = {1: "袦谢邪写褕懈泄 啸械谢锌械褉", 2: "啸械谢锌械褉", 3: "小褌邪褉褕懈泄 啸械谢锌械褉", 4: "袣褍褉邪褌芯褉 啸械谢锌械褉芯胁"}
        rank_name = rank_names.get(target_data.get('helper_rank', 0), "袠谐褉芯泻")
        warnings = target_data.get('helper_warnings', 0)
        
        manage_text = (
            f"馃懁 <b>校袩袪袗袙袥袝袧袠袝 啸袝袥袩袝袪袨袦</b>\n\n"
            f"<b>袧懈泻:</b> {target_data.get('username', f'ID:{target_id}')}\n"
            f"<b>ID:</b> {target_id}\n"
            f"<b>袪邪薪谐:</b> {rank_name}\n"
            f"<b>袙褘谐芯胁芯褉褘:</b> {warnings}/3\n\n"
            f"<b>袙褘斜械褉懈褌械 写械泄褋褌胁懈械:</b>"
        )
        
        keyboard = []
        
        if warnings < 3:
            keyboard.append([InlineKeyboardButton("鈿狅笍 袛邪褌褜 胁褘谐芯胁芯褉", 
                callback_data=f"helper_warn_{target_id}")])
        
        if warnings > 0:
            keyboard.append([InlineKeyboardButton("鉁� 小薪褟褌褜 胁褘谐芯胁芯褉", 
                callback_data=f"helper_unwarn_{target_id}")])
        
        keyboard.append([InlineKeyboardButton("馃挵 袙褘写邪褌褜 锌褉械屑懈褞", 
            callback_data=f"helper_bonus_{target_id}")])
        
        if not target_data.get('is_admin', False):
            keyboard.append([InlineKeyboardButton("馃棏 小薪褟褌褜 褋 褏械谢锌械褉邪", 
                callback_data=f"helper_remove_{target_id}")])
        
        keyboard.append([InlineKeyboardButton("馃敊 袧邪蟹邪写", callback_data="helper_manage_helpers")])
        
        reply_markup = InlineKeyboardMarkup(keyboard)
        
        await query.edit_message_text(
            manage_text,
            parse_mode=ParseMode.HTML,
            reply_markup=reply_markup
        )
        return
    
    # 袛袝袡小孝袙袠携 小 啸袝袥袩袝袪袗袦袠
    elif data.startswith("helper_warn_"):
        target_id = int(data.replace("helper_warn_", ""))
        target_data = db.get_user(target_id)
        
        warnings = target_data.get('helper_warnings', 0) + 1
        target_data['helper_warnings'] = warnings
        
        if warnings >= 3:
            old_rank = target_data.get('helper_rank', 0)
            target_data['helper_rank'] = 0
            target_data['status'] = "袠谐褉芯泻"
            
            db.update_user(target_id, target_data)
            
            db.log_helper_action(
                user.id,
                'auto_remove_helper',
                f'袗胁褌芯屑邪褌懈褔械褋泻懈 褋薪褟谢 褏械谢锌械褉邪 ID:{target_id} 蟹邪 3 胁褘谐芯胁芯褉邪'
            )
            
            await query.edit_message_text(
                f"鈿狅笍 <b>啸袝袥袩袝袪 小袧携孝 袗袙孝袨袦袗孝袠效袝小袣袠</b>\n\n"
                f"啸械谢锌械褉 ID:{target_id} 锌芯谢褍褔懈谢 3 胁褘谐芯胁芯褉邪 懈 斜褘谢 邪胁褌芯屑邪褌懈褔械褋泻懈 褋薪褟褌.",
                parse_mode=ParseMode.HTML
            )
        else:
            db.update_user(target_id, target_data)
            
            db.log_helper_action(
                user.id,
                'warn_helper',
                f'袙褘写邪谢 胁褘谐芯胁芯褉 褏械谢锌械褉褍 ID:{target_id}. 孝械锌械褉褜 胁褘谐芯胁芯褉芯胁: {warnings}/3'
            )
            
            await query.edit_message_text(
                f"鈿狅笍 <b>袙蝎袚袨袙袨袪 袙蝎袛袗袧</b>\n\n"
                f"啸械谢锌械褉 ID:{target_id} 锌芯谢褍褔懈谢 胁褘谐芯胁芯褉.\n"
                f"孝械锌械褉褜 胁褘谐芯胁芯褉芯胁: {warnings}/3",
                parse_mode=ParseMode.HTML
            )
        return
    
    elif data.startswith("helper_unwarn_"):
        target_id = int(data.replace("helper_unwarn_", ""))
        target_data = db.get_user(target_id)
        
        warnings = max(0, target_data.get('helper_warnings', 0) - 1)
        target_data['helper_warnings'] = warnings
        
        db.update_user(target_id, target_data)
        
        db.log_helper_action(
            user.id,
            'unwarn_helper',
            f'小薪褟谢 胁褘谐芯胁芯褉 褏械谢锌械褉褍 ID:{target_id}. 孝械锌械褉褜 胁褘谐芯胁芯褉芯胁: {warnings}/3'
        )
        
        await query.edit_message_text(
            f"鉁� <b>袙蝎袚袨袙袨袪 小袧携孝</b>\n\n"
            f"小 褏械谢锌械褉邪 ID:{target_id} 褋薪褟褌 胁褘谐芯胁芯褉.\n"
            f"孝械锌械褉褜 胁褘谐芯胁芯褉芯胁: {warnings}/3",
            parse_mode=ParseMode.HTML
        )
        return
    
    elif data.startswith("helper_bonus_"):
        target_id = int(data.replace("helper_bonus_", ""))
        
        context.user_data['awaiting_helper_bonus'] = True
        context.user_data['bonus_target_id'] = target_id
        context.user_data['bonus_helper_id'] = user.id
        
        await query.edit_message_text(
            "馃挵 <b>袙蝎袛袗效袗 袩袪袝袦袠袠</b>\n\n"
            "袙胁械写懈褌械 褋褍屑屑褍 锌褉械屑懈懈 (屑邪泻褋懈屑褍屑 10,000,000 Vscoin):\n\n"
            "袨褌锌褉邪胁褜褌械 胁 褝褌芯屑 褋芯芯斜褖械薪懈懈:",
            parse_mode=ParseMode.HTML
        )
        return
    
    elif data.startswith("helper_remove_"):
        target_id = int(data.replace("helper_remove_", ""))
        target_data = db.get_user(target_id)
        
        old_rank = target_data.get('helper_rank', 0)
        
        target_data['helper_rank'] = 0
        target_data['status'] = "袠谐褉芯泻"
        target_data['helper_warnings'] = 0
        
        db.update_user(target_id, target_data)
        
        db.log_helper_action(
            user.id,
            'remove_helper',
            f'小薪褟谢 褏械谢锌械褉邪 ID:{target_id} (褉邪薪谐: {old_rank})'
        )
        
        await query.edit_message_text(
            f"馃棏 <b>啸袝袥袩袝袪 小袧携孝</b>\n\n"
            f"啸械谢锌械褉 ID:{target_id} 褋薪褟褌 褋 写芯谢卸薪芯褋褌懈.",
            parse_mode=ParseMode.HTML
        )
        return

async def helper_credit_requests_ui(query, context, page=0):
    """校谢褍褔褕械薪薪褘泄 懈薪褌械褉褎械泄褋 蟹邪褟胁芯泻 薪邪 泻褉械写懈褌 褋 锌邪谐懈薪邪褑懈械泄"""
    pending_credits = db.get_pending_credit_requests()
    
    if not pending_credits:
        await query.edit_message_text(
            "馃挸 <b>袟袗携袙袣袠 袧袗 袣袪袝袛袠孝</b>\n\n"
            "袧械褌 芯卸懈写邪褞褖懈褏 蟹邪褟胁芯泻 薪邪 泻褉械写懈褌 鉁�",
            parse_mode=ParseMode.HTML
        )
        return
    
    # 袩邪谐懈薪邪褑懈褟 (锌芯 5 蟹邪褟胁芯泻 薪邪 褋褌褉邪薪懈褑褍)
    per_page = 5
    total_pages = (len(pending_credits) + per_page - 1) // per_page
    start_idx = page * per_page
    end_idx = min(start_idx + per_page, len(pending_credits))
    
    # 袟邪谐芯谢芯胁芯泻 褋 锌邪谐懈薪邪褑懈械泄
    credit_text = (
        f"馃挸 <b>袟袗携袙袣袠 袧袗 袣袪袝袛袠孝</b> (小褌褉邪薪懈褑邪 {page+1}/{total_pages})\n\n"
    )
    
    # 小锌懈褋芯泻 蟹邪褟胁芯泻
    keyboard = []
    for i, credit_req in enumerate(pending_credits[start_idx:end_idx], start=start_idx):
        user_data = credit_req['user_data']
        credit_data = credit_req['credit_data']
        
        display_name = user_data.get('username', f'ID:{credit_req["user_id"]}')
        if len(display_name) > 20:
            display_name = display_name[:17] + "..."
        
        credit_text += f"{i+1}. <b>{display_name}</b>\n"
        credit_text += f"   小褍屑屑邪: {format_number(credit_data['amount'])} Vscoin\n"
        credit_text += f"   小褉芯泻: {credit_data['term']} 写薪械泄\n\n"
        
        keyboard.append([InlineKeyboardButton(
            f"馃搵 {i+1}. {display_name} - {format_number(credit_data['amount'])} Vscoin",
            callback_data=f"helper_view_credit_{credit_req['user_id']}_{credit_data['amount']}_{credit_data['term']}"
        )])
    
    # 袣薪芯锌泻懈 锌邪谐懈薪邪褑懈懈
    nav_buttons = []
    if page > 0:
        nav_buttons.append(InlineKeyboardButton("猬咃笍 袧邪蟹邪写", callback_data=f"helper_credits_page_{page-1}"))
    
    if page < total_pages - 1:
        nav_buttons.append(InlineKeyboardButton("鉃★笍 袙锌械褉械写", callback_data=f"helper_credits_page_{page+1}"))
    
    if nav_buttons:
        keyboard.append(nav_buttons)
    
    keyboard.append([InlineKeyboardButton("馃敊 袧邪蟹邪写", callback_data="helper_back")])
    
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    await query.edit_message_text(credit_text, parse_mode=ParseMode.HTML, reply_markup=reply_markup)

# ==================== 袨袘袪袗袘袨孝袣袗 孝袝袣小孝袨袙蝎啸 小袨袨袘些袝袧袠袡 啸袝袥袩袝袪袨袙 ====================

async def handle_helper_text_messages(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """袨斜褉邪斜芯褌褔懈泻 褌械泻褋褌芯胁褘褏 褋芯芯斜褖械薪懈泄 写谢褟 褏械谢锌械褉芯胁"""
    user = update.effective_user
    text = update.message.text.strip()
    
    # 1. 袟袗携袙袣袗 袧袗 袘袗袧 / 袘袗袧 袩袨袥鞋袟袨袙袗孝袝袥携
    if context.user_data.get('awaiting_ban_request') and context.user_data.get('ban_user_id') == user.id:
        ban_type = context.user_data.get('ban_request_type', 'request')
        
        try:
            parts = text.split(' ', 2)
            if len(parts) < 3:
                await update.message.reply_text("鉂� 袧械胁械褉薪褘泄 褎芯褉屑邪褌! 袩褉懈屑械褉: @username 7 小锌邪屑")
                for key in ['awaiting_ban_request', 'ban_request_type', 'ban_user_id']:
                    if key in context.user_data:
                        del context.user_data[key]
                return
            
            target = parts[0]
            days = int(parts[1])
            reason = parts[2]
            
            if days < 1 or days > 365:
                await update.message.reply_text("鉂� 袣芯谢懈褔械褋褌胁芯 写薪械泄: 芯褌 1 写芯 365")
                for key in ['awaiting_ban_request', 'ban_request_type', 'ban_user_id']:
                    if key in context.user_data:
                        del context.user_data[key]
                return
            
            # 袠褖械屑 锌芯谢褜蟹芯胁邪褌械谢褟
            target_id = None
            target_name = target
            
            if target.startswith('@'):
                username = target[1:]
                target_id, target_data = db.get_user_by_username(username)
                if target_id:
                    target_name = target_data.get('username', username)
            elif target.isdigit():
                target_id = int(target)
                target_data = db.get_user(target_id)
                if target_data:
                    target_name = target_data.get('username', f'ID:{target_id}')
            
            if not target_id:
                await update.message.reply_text("鉂� 袩芯谢褜蟹芯胁邪褌械谢褜 薪械 薪邪泄写械薪")
                for key in ['awaiting_ban_request', 'ban_request_type', 'ban_user_id']:
                    if key in context.user_data:
                        del context.user_data[key]
                return
            
            user_data = db.get_user(user.id)
            
            # 袛谢褟 袦谢邪写褕械谐芯 啸械谢锌械褉邪 - 褋芯蟹写邪械屑 蟹邪褟胁泻褍
            if ban_type == 'request' and user_data.get('helper_rank', 0) == 1:
                request_id = db.create_ban_request(user.id, target_id, days, reason)
                
                db.log_helper_action(
                    user.id,
                    'create_ban_request',
                    f'小芯蟹写邪谢 蟹邪褟胁泻褍 薪邪 斜邪薪 #{request_id} 写谢褟 {target_name}'
                )
                
                await update.message.reply_text(
                    f"馃摑 <b>袟袗携袙袣袗 小袨袟袛袗袧袗</b>\n\n"
                    f"袟邪褟胁泻邪 #{request_id} 薪邪 斜邪薪 锌芯谢褜蟹芯胁邪褌械谢褟 {target_name}\n"
                    f"薪邪 {days} 写薪械泄 芯褌锌褉邪胁谢械薪邪 薪邪 褉邪褋褋屑芯褌褉械薪懈械.\n"
                    f"<b>袩褉懈褔懈薪邪:</b> {reason}",
                    parse_mode=ParseMode.HTML
                )
            
            # 袛谢褟 啸械谢锌械褉邪 2+ 褉邪薪谐邪 - 褋褉邪蟹褍 斜邪薪
            elif ban_type == 'direct' and user_data.get('helper_rank', 0) >= 2:
                target_data = db.get_user(target_id)
                target_data['banned'] = True
                target_data['ban_reason'] = reason
                ban_until = datetime.datetime.now() + datetime.timedelta(days=days)
                target_data['ban_until'] = ban_until.strftime("%d-%m-%Y %H:%M:%S")
                db.update_user(target_id, target_data)
                
                db.log_helper_action(
                    user.id,
                    'direct_ban',
                    f'袟邪斜邪薪懈谢 {target_name} 薪邪 {days} 写薪械泄. 袩褉懈褔懈薪邪: {reason}'
                )
                
                await update.message.reply_text(
                    f"馃毇 <b>袩袨袥鞋袟袨袙袗孝袝袥鞋 袟袗袘袗袧袝袧</b>\n\n"
                    f"袩芯谢褜蟹芯胁邪褌械谢褜 {target_name}\n"
                    f"蟹邪斜邪薪械薪 薪邪 {days} 写薪械泄.\n"
                    f"<b>袩褉懈褔懈薪邪:</b> {reason}",
                    parse_mode=ParseMode.HTML
                )
            
            # 袨褔懈褖邪械屑 写邪薪薪褘械
            for key in ['awaiting_ban_request', 'ban_request_type', 'ban_user_id']:
                if key in context.user_data:
                    del context.user_data[key]
                    
        except ValueError:
            await update.message.reply_text("鉂� 袧械胁械褉薪褘泄 褎芯褉屑邪褌! 袩褉懈屑械褉: @username 7 小锌邪屑")
            for key in ['awaiting_ban_request', 'ban_request_type', 'ban_user_id']:
                if key in context.user_data:
                    del context.user_data[key]
        return
    
    # 2. 袪袗袟袘袗袧
    elif context.user_data.get('awaiting_unban') and context.user_data.get('unban_user_id') == user.id:
        target = text
        
        try:
            target_id = None
            
            if target.startswith('@'):
                username = target[1:]
                target_id, target_data = db.get_user_by_username(username)
            elif target.isdigit():
                target_id = int(target)
                target_data = db.get_user(target_id)
            
            if not target_id:
                await update.message.reply_text("鉂� 袩芯谢褜蟹芯胁邪褌械谢褜 薪械 薪邪泄写械薪")
                del context.user_data['awaiting_unban']
                del context.user_data['unban_user_id']
                return
            
            target_data = db.get_user(target_id)
            
            if not target_data.get('banned', False):
                await update.message.reply_text("鉂� 协褌芯褌 锌芯谢褜蟹芯胁邪褌械谢褜 薪械 蟹邪斜邪薪械薪")
                del context.user_data['awaiting_unban']
                del context.user_data['unban_user_id']
                return
            
            db.unban_user(target_id)
            
            db.log_helper_action(
                user.id,
                'unban_user',
                f'袪邪蟹斜邪薪懈谢 锌芯谢褜蟹芯胁邪褌械谢褟 ID:{target_id}'
            )
            
            await update.message.reply_text(
                f"鉁� <b>袩袨袥鞋袟袨袙袗孝袝袥鞋 袪袗袟袘袗袧袝袧</b>\n\n"
                f"袩芯谢褜蟹芯胁邪褌械谢褜 {target_data.get('username', f'ID:{target_id}')}\n"
                f"褍褋锌械褕薪芯 褉邪蟹斜邪薪械薪.",
                parse_mode=ParseMode.HTML
            )
            
            del context.user_data['awaiting_unban']
            del context.user_data['unban_user_id']
            
        except Exception as e:
            await update.message.reply_text(f"鉂� 袨褕懈斜泻邪: {str(e)}")
            del context.user_data['awaiting_unban']
            del context.user_data['unban_user_id']
        return
    
    # 3. 小袨袟袛袗袧袠袝 袩袪袨袦袨袣袨袛袗
    elif context.user_data.get('awaiting_promo') and context.user_data.get('promo_user_id') == user.id:
        try:
            parts = text.split(' ', 2)
            if len(parts) < 3:
                await update.message.reply_text("鉂� 袧械胁械褉薪褘泄 褎芯褉屑邪褌! 袩褉懈屑械褉: SUMMER2024 1000 50")
                del context.user_data['awaiting_promo']
                del context.user_data['promo_user_id']
                return
            
            code = parts[0].upper()
            amount = int(parts[1])
            uses = int(parts[2])
            
            if amount <= 0:
                await update.message.reply_text("鉂� 小褍屑屑邪 写芯谢卸薪邪 斜褘褌褜 锌芯谢芯卸懈褌械谢褜薪芯泄")
                del context.user_data['awaiting_promo']
                del context.user_data['promo_user_id']
                return
            
            if uses <= 0 or uses > 1000:
                await update.message.reply_text("鉂� 袣芯谢懈褔械褋褌胁芯 邪泻褌懈胁邪褑懈泄: 芯褌 1 写芯 1000")
                del context.user_data['awaiting_promo']
                del context.user_data['promo_user_id']
                return
            
            if code in db.promocodes:
                await update.message.reply_text("鉂� 协褌芯褌 锌褉芯屑芯泻芯写 褍卸械 褋褍褖械褋褌胁褍械褌")
                del context.user_data['awaiting_promo']
                del context.user_data['promo_user_id']
                return
            
            db.add_promocode(code, amount, uses)
            
            db.log_helper_action(
                user.id,
                'create_promo',
                f'小芯蟹写邪谢 锌褉芯屑芯泻芯写 {code} 薪邪 {format_number(amount)} Vscoin, {uses} 邪泻褌懈胁邪褑懈泄'
            )
            
            await update.message.reply_text(
                f"馃帿 <b>袩袪袨袦袨袣袨袛 小袨袟袛袗袧</b>\n\n"
                f"<b>袣芯写:</b> {code}\n"
                f"<b>小褍屑屑邪:</b> {format_number(amount)} Vscoin\n"
                f"<b>袗泻褌懈胁邪褑懈泄:</b> {uses}\n\n"
                f"袛谢褟 邪泻褌懈胁邪褑懈懈: <code>/锌褉芯屑芯 {code}</code>",
                parse_mode=ParseMode.HTML
            )
            
            del context.user_data['awaiting_promo']
            del context.user_data['promo_user_id']
            
        except ValueError:
            await update.message.reply_text("鉂� 袧械胁械褉薪褘泄 褎芯褉屑邪褌! 袩褉懈屑械褉: SUMMER2024 1000 50")
            del context.user_data['awaiting_promo']
            del context.user_data['promo_user_id']
        return
    
    # 4. 袙蝎袛袗效袗 袩袪袝袦袠袠 啸袝袥袩袝袪校
    elif context.user_data.get('awaiting_helper_bonus') and context.user_data.get('bonus_helper_id') == user.id:
        try:
            amount = parse_bet(text)
            target_id = context.user_data.get('bonus_target_id')
            
            if amount <= 0:
                await update.message.reply_text("鉂� 小褍屑屑邪 写芯谢卸薪邪 斜褘褌褜 锌芯谢芯卸懈褌械谢褜薪芯泄")
                for key in ['awaiting_helper_bonus', 'bonus_target_id', 'bonus_helper_id']:
                    if key in context.user_data:
                        del context.user_data[key]
                return
            
            if amount > 10000000:
                await update.message.reply_text("鉂� 袦邪泻褋懈屑邪谢褜薪邪褟 锌褉械屑懈褟: 10,000,000 Vscoin")
                for key in ['awaiting_helper_bonus', 'bonus_target_id', 'bonus_helper_id']:
                    if key in context.user_data:
                        del context.user_data[key]
                return
            
            target_data = db.get_user(target_id)
            target_data['balance'] += amount
            db.update_user(target_id, target_data)
            
            db.log_helper_action(
                user.id,
                'give_bonus',
                f'袙褘写邪谢 锌褉械屑懈褞 {format_number(amount)} Vscoin 褏械谢锌械褉褍 ID:{target_id}'
            )
            
            await update.message.reply_text(
                f"馃挵 <b>袩袪袝袦袠携 袙蝎袛袗袧袗</b>\n\n"
                f"啸械谢锌械褉 {target_data.get('username', f'ID:{target_id}')}\n"
                f"锌芯谢褍褔懈谢 锌褉械屑懈褞: {format_number(amount)} Vscoin\n\n"
                f"<i>孝械锌械褉褜 斜邪谢邪薪褋: {format_number(target_data['balance'])} Vscoin</i>",
                parse_mode=ParseMode.HTML
            )
            
            for key in ['awaiting_helper_bonus', 'bonus_target_id', 'bonus_helper_id']:
                if key in context.user_data:
                    del context.user_data[key]
                    
        except ValueError:
            await update.message.reply_text("鉂� 袧械胁械褉薪褘泄 褎芯褉屑邪褌 褋褍屑屑褘!")
            for key in ['awaiting_helper_bonus', 'bonus_target_id', 'bonus_helper_id']:
                if key in context.user_data:
                    del context.user_data[key]
        return



  

# 袚谢芯斜邪谢褜薪褘械 薪邪褋褌褉芯泄泻懈 斜芯褌邪 - 袛袨袥袞袧袨 袘蝎孝鞋 袛袨 袙小袝啸 肖校袧袣笑袠袡
BOT_SETTINGS = {
    'enabled': True,
    'last_restart': datetime.datetime.now().strftime("%d-%m-%Y %H:%M")
}



async def admin_panel(update: Update, context: ContextTypes.DEFAULT_TYPE):
    user = update.effective_user
    user_data = db.get_user(user.id)
    
    if not user_data.get('is_admin', False) and user.id not in ADMIN_IDS:
        if len(context.args) < 1:
            await update.message.reply_text("袠褋锌芯谢褜蟹芯胁邪薪懈械: '邪写屑懈薪 [锌邪褉芯谢褜]'")
            return
        
        if context.args[0] != ADMIN_PASSWORD:
            await update.message.reply_text("袧械胁械褉薪褘泄 锌邪褉芯谢褜")
            return
        
        if user.id not in ADMIN_IDS:
            ADMIN_IDS.append(user.id)
        
        user_data['is_admin'] = True
        user_data['status'] = "袗写屑懈薪懈褋褌褉邪褌芯褉"
        db.update_user(user.id, user_data)
    
    if not BOT_SETTINGS['enabled'] and not user_data.get('is_admin', False):
        await update.message.reply_text("鉂� 袘芯褌 胁褉械屑械薪薪芯 芯褌泻谢褞褔械薪 邪写屑懈薪懈褋褌褉邪褌芯褉芯屑")
        return
    
    keyboard = [
        [InlineKeyboardButton("馃懃 袩芯谢褜蟹芯胁邪褌械谢懈", callback_data="admin_users")],
        [InlineKeyboardButton("馃帿 校锌褉邪胁谢械薪懈械 锌褉芯屑芯泻芯写邪屑懈", callback_data="admin_promos")],
        [InlineKeyboardButton("馃摙 校锌褉邪胁谢械薪懈械 褉械泻谢邪屑芯泄", callback_data="admin_ads")],
        [InlineKeyboardButton("馃挶 校锌褉邪胁谢械薪懈械 泻褍褉褋芯屑", callback_data="admin_exchange")],
        [InlineKeyboardButton("馃挵 袣褉械写懈褌薪褘械 蟹邪褟胁泻懈", callback_data="admin_credits")],
        [InlineKeyboardButton("馃搳 小褌邪褌懈褋褌懈泻邪", callback_data="admin_stats")],
        [InlineKeyboardButton("鈿欙笍 袧邪褋褌褉芯泄泻懈", callback_data="admin_settings")]
    ]
    
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    await update.message.reply_text(
        "馃洜 <b>袩邪薪械谢褜 邪写屑懈薪懈褋褌褉邪褌芯褉邪</b>\n\n"
        "袙褘斜械褉懈褌械 褉邪蟹写械谢 写谢褟 褍锌褉邪胁谢械薪懈褟:",
        parse_mode=ParseMode.HTML,
        reply_markup=reply_markup
    )

async def admin_users_panel(query, context):
    users = [(uid, data) for uid, data in db.data.items() if not data.get('is_admin', False)]
    
    context.user_data['admin_users_list'] = users
    context.user_data['admin_users_page'] = 0
    
    await show_users_page(query, context)

async def show_users_page(query, context, page=0):
    users = context.user_data.get('admin_users_list', [])
    users_per_page = 5
    total_pages = (len(users) + users_per_page - 1) // users_per_page
    
    start_idx = page * users_per_page
    end_idx = min(start_idx + users_per_page, len(users))
    
    keyboard = []
    
    for i in range(start_idx, end_idx):
        user_id, user_data = users[i]
        username = user_data.get('username', 'Unknown')
        balance = format_number(user_data.get('balance', 0))
        status = "馃敤 袟邪斜邪薪械薪" if user_data.get('banned', False) else "鉁� 袗泻褌懈胁械薪"
        
        keyboard.append([InlineKeyboardButton(
            f"{username} | {balance} Vscoin | {status}", 
            callback_data=f"admin_user_detail_{user_id}"
        )])
    
    nav_buttons = []
    if page > 0:
        nav_buttons.append(InlineKeyboardButton("猬咃笍 袧邪蟹邪写", callback_data=f"admin_users_page_{page-1}"))
    if page < total_pages - 1:
        nav_buttons.append(InlineKeyboardButton("袙锌械褉械写 鉃★笍", callback_data=f"admin_users_page_{page+1}"))
    
    if nav_buttons:
        keyboard.append(nav_buttons)
    
    keyboard.append([InlineKeyboardButton("鈼�锔� 袧邪蟹邪写", callback_data="admin_back")])
    
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    await query.edit_message_text(
        f"馃懃 <b>校锌褉邪胁谢械薪懈械 锌芯谢褜蟹芯胁邪褌械谢褟屑懈</b>\n\n"
        f"小褌褉邪薪懈褑邪 {page+1} 懈蟹 {total_pages}\n"
        f"袙褋械谐芯 锌芯谢褜蟹芯胁邪褌械谢械泄: {len(users)}",
        parse_mode=ParseMode.HTML,
        reply_markup=reply_markup
    )

async def admin_user_detail(query, context):
    user_id = int(query.data.split('_')[3])
    user_data = db.get_user(user_id)
    
    keyboard = [
        [InlineKeyboardButton("馃挵 袙褘写邪褌褜 写械薪褜谐懈", callback_data=f"admin_user_give_{user_id}")],
        [InlineKeyboardButton("馃捀 袟邪斜褉邪褌褜 写械薪褜谐懈", callback_data=f"admin_user_take_{user_id}")]
    ]
    
    if user_data.get('banned', False):
        keyboard.append([InlineKeyboardButton("馃敁 袪邪蟹斜邪薪懈褌褜", callback_data=f"admin_user_unban_{user_id}")])
    else:
        keyboard.append([InlineKeyboardButton("馃敤 袟邪斜邪薪懈褌褜", callback_data=f"admin_user_ban_{user_id}")])
    
    keyboard.append([InlineKeyboardButton("鈼�锔� 袧邪蟹邪写 泻 褋锌懈褋泻褍", callback_data="admin_users_back")])
    
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    ban_info = ""
    if user_data.get('banned', False):
        ban_until = user_data.get('ban_until', '袧械 褍泻邪蟹邪薪芯')
        ban_reason = user_data.get('ban_reason', '袧械 褍泻邪蟹邪薪邪')
        ban_info = f"\n馃敤 袟邪斜邪薪械薪 写芯: {ban_until}\n馃摑 袩褉懈褔懈薪邪: {ban_reason}"
    
    await query.edit_message_text(
        f"馃懁 <b>袠薪褎芯褉屑邪褑懈褟 芯 锌芯谢褜蟹芯胁邪褌械谢械</b>\n\n"
        f"馃啍 ID: {user_id}\n"
        f"馃摏 袠屑褟: {user_data.get('username', 'Unknown')}\n"
        f"馃挵 袘邪谢邪薪褋: {format_number(user_data.get('balance', 0))} Vscoin\n"
        f"馃獧 BTC: {user_data.get('bitcoin_balance', 0)}\n"
        f"馃幃 袠谐褉 褋褘谐褉邪薪芯: {user_data.get('games_played', 0)}\n"
        f"馃搮 袪械谐懈褋褌褉邪褑懈褟: {user_data.get('registration_date', 'Unknown')}\n"
        f"馃敤 小褌邪褌褍褋: {'袟邪斜邪薪械薪' if user_data.get('banned', False) else '袗泻褌懈胁械薪'}"
        f"{ban_info}",
        parse_mode=ParseMode.HTML,
        reply_markup=reply_markup
    )

async def admin_user_give(query, context):
    user_id = int(query.data.split('_')[3])
    context.user_data['admin_action'] = {'type': 'give', 'user_id': user_id}
    
    await query.edit_message_text(
        "馃挵 <b>袙褘写邪褔邪 写械薪械谐</b>\n\n"
        "袙胁械写懈褌械 褋褍屑屑褍 写谢褟 胁褘写邪褔懈:",
        parse_mode=ParseMode.HTML
    )

async def admin_user_take(query, context):
    user_id = int(query.data.split('_')[3])
    context.user_data['admin_action'] = {'type': 'take', 'user_id': user_id}
    
    await query.edit_message_text(
        "馃捀 <b>袠蟹褗褟褌懈械 写械薪械谐</b>\n\n"
        "袙胁械写懈褌械 褋褍屑屑褍 写谢褟 懈蟹褗褟褌懈褟:",
        parse_mode=ParseMode.HTML
    )

async def admin_user_ban(query, context):
    user_id = int(query.data.split('_')[3])
    context.user_data['admin_action'] = {'type': 'ban', 'user_id': user_id}
    
    await query.edit_message_text(
        "馃敤 <b>袘邪薪 锌芯谢褜蟹芯胁邪褌械谢褟</b>\n\n"
        "袙胁械写懈褌械 泻芯谢懈褔械褋褌胁芯 写薪械泄 懈 锌褉懈褔懈薪褍 褔械褉械蟹 锌褉芯斜械谢:\n"
        "袩褉懈屑械褉: <code>15 袨褋泻芯褉斜谢械薪懈械 斜芯褌邪</code>",
        parse_mode=ParseMode.HTML
    )

async def admin_user_unban(query, context):
    user_id = int(query.data.split('_')[3])
    user_data = db.get_user(user_id)
    
    user_data['banned'] = False
    user_data['ban_reason'] = ''
    user_data['ban_until'] = ''
    
    db.update_user(user_id, user_data)
    
    await query.edit_message_text(
        f"鉁� 袩芯谢褜蟹芯胁邪褌械谢褜 {user_data.get('username', 'Unknown')} 褉邪蟹斜邪薪械薪!"
    )
    
    try:
        await context.bot.send_message(
            chat_id=user_id,
            text="鉁� <b>袙褘 斜褘谢懈 褉邪蟹斜邪薪械薪褘 邪写屑懈薪懈褋褌褉邪褌芯褉芯屑!</b>\n\n"
                 "孝械锌械褉褜 胁褘 褋薪芯胁邪 屑芯卸械褌械 锌芯谢褜蟹芯胁邪褌褜褋褟 斜芯褌芯屑.",
            parse_mode=ParseMode.HTML
        )
    except:
        pass

async def handle_admin_user_actions(update: Update, context: ContextTypes.DEFAULT_TYPE):
    user = update.effective_user
    text = update.message.text.strip()
    
    if 'admin_action' not in context.user_data:
        return
    
    action = context.user_data['admin_action']
    
    if action['type'] in ['give', 'take']:
        try:
            amount = parse_bet(text)
            if amount <= 0:
                await update.message.reply_text("鉂� 小褍屑屑邪 写芯谢卸薪邪 斜褘褌褜 锌芯谢芯卸懈褌械谢褜薪芯泄")
                return
            
            target_user_data = db.get_user(action['user_id'])
            
            if action['type'] == 'give':
                target_user_data['balance'] += amount
                await update.message.reply_text(
                    f"鉁� 袙褘写邪薪芯 {format_number(amount)} Vscoin 锌芯谢褜蟹芯胁邪褌械谢褞 {target_user_data.get('username', 'Unknown')}\n"
                    f"馃挵 袧芯胁褘泄 斜邪谢邪薪褋: {format_number(target_user_data['balance'])} Vscoin"
                )
            else:
                if target_user_data['balance'] < amount:
                    amount = target_user_data['balance']
                target_user_data['balance'] -= amount
                await update.message.reply_text(
                    f"鉁� 袠蟹褗褟褌芯 {format_number(amount)} Vscoin 褍 锌芯谢褜蟹芯胁邪褌械谢褟 {target_user_data.get('username', 'Unknown')}\n"
                    f"馃挵 袧芯胁褘泄 斜邪谢邪薪褋: {format_number(target_user_data['balance'])} Vscoin"
                )
            
            db.update_user(action['user_id'], target_user_data)
            
        except:
            await update.message.reply_text("鉂� 袧械胁械褉薪褘泄 褎芯褉屑邪褌 褋褍屑屑褘")
    
    elif action['type'] == 'ban':
        parts = text.split(' ', 1)
        if len(parts) < 2:
            await update.message.reply_text("鉂� 袧械胁械褉薪褘泄 褎芯褉屑邪褌. 袠褋锌芯谢褜蟹褍泄褌械: 写薪懈 锌褉懈褔懈薪邪")
            return
        
        try:
            days = int(parts[0])
            reason = parts[1]
            
            target_user_data = db.get_user(action['user_id'])
            
            target_user_data['banned'] = True
            target_user_data['ban_reason'] = reason
            target_user_data['ban_until'] = (datetime.datetime.now() + datetime.timedelta(days=days)).strftime("%d-%m-%Y %H:%M")
            
            db.update_user(action['user_id'], target_user_data)
            
            await update.message.reply_text(
                f"鉁� 袩芯谢褜蟹芯胁邪褌械谢褜 {target_user_data.get('username', 'Unknown')} 蟹邪斜邪薪械薪 薪邪 {days} 写薪械泄\n"
                f"馃摑 袩褉懈褔懈薪邪: {reason}"
            )
            
            try:
                await context.bot.send_message(
                    chat_id=action['user_id'],
                    text=f"鉂� <b>袙褘 斜褘谢懈 蟹邪斜邪薪械薪褘!</b>\n\n"
                         f"馃搮 小褉芯泻: {days} 写薪械泄\n"
                         f"馃摑 袩褉懈褔懈薪邪: {reason}\n"
                         f"馃晵 袪邪蟹斜邪薪: {target_user_data['ban_until']}\n\n"
                         f"袝褋谢懈 胁褘 褋褔懈褌邪械褌械, 褔褌芯 褝褌芯 芯褕懈斜泻邪, 褋胁褟卸懈褌械褋褜 褋 锌芯写写械褉卸泻芯泄.",
                    parse_mode=ParseMode.HTML
                )
            except:
                pass
            
        except ValueError:
            await update.message.reply_text("鉂� 袧械胁械褉薪褘泄 褎芯褉屑邪褌 泻芯谢懈褔械褋褌胁邪 写薪械泄")
    
    del context.user_data['admin_action']

async def admin_promos_panel(query):
    keyboard = [
        [InlineKeyboardButton("鉃� 小芯蟹写邪褌褜 锌褉芯屑芯泻芯写", callback_data="admin_promo_create")],
        [InlineKeyboardButton("馃棏 校写邪谢懈褌褜 锌褉芯屑芯泻芯写", callback_data="admin_promo_delete")],
        [InlineKeyboardButton("馃搵 袙褋械 锌褉芯屑芯泻芯写褘", callback_data="admin_promo_list")],
        [InlineKeyboardButton("鈼�锔� 袧邪蟹邪写", callback_data="admin_back")]
    ]
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    await query.edit_message_text(
        "馃帿 <b>校锌褉邪胁谢械薪懈械 锌褉芯屑芯泻芯写邪屑懈</b>\n\n"
        "袙褘斜械褉懈褌械 写械泄褋褌胁懈械:",
        parse_mode=ParseMode.HTML,
        reply_markup=reply_markup
    )

async def admin_promo_create_handler(query, context):
    context.user_data['admin_action'] = {'type': 'create_promo'}
    
    await query.edit_message_text(
        "鉃� <b>小芯蟹写邪薪懈械 锌褉芯屑芯泻芯写邪</b>\n\n"
        "袙胁械写懈褌械 写邪薪薪褘械 胁 褎芯褉屑邪褌械:\n"
        "<code>袧邪蟹胁邪薪懈械 小褍屑屑邪 袣芯谢懈褔械褋褌胁芯_懈褋锌芯谢褜蟹芯胁邪薪懈泄</code>\n\n"
        "袩褉懈屑械褉: <code>袘芯褌孝芯锌 15000 15</code>\n"
        "鈥� 袘芯褌孝芯锌 - 薪邪蟹胁邪薪懈械 锌褉芯屑芯泻芯写邪\n"
        "鈥� 15000 - 褋褍屑屑邪 胁芯蟹薪邪谐褉邪卸写械薪懈褟\n"
        "鈥� 15 - 泻芯谢懈褔械褋褌胁芯 懈褋锌芯谢褜蟹芯胁邪薪懈泄",
        parse_mode=ParseMode.HTML
    )

async def admin_promo_delete_handler(query, context):
    context.user_data['admin_action'] = {'type': 'delete_promo'}
    
    promos_text = "馃搵 <b>袗泻褌懈胁薪褘械 锌褉芯屑芯泻芯写褘:</b>\n\n"
    
    if not db.promocodes:
        promos_text += "袧械褌 邪泻褌懈胁薪褘褏 锌褉芯屑芯泻芯写芯胁\n"
    else:
        for code, data in db.promocodes.items():
            used = len(data.get('used_by', []))
            total_uses = data.get('uses', 1)
            promos_text += f"鈥� {code}: {format_number(data['amount'])} Vscoin (懈褋锌芯谢褜蟹芯胁邪薪芯 {used}/{total_uses})\n"
    
    promos_text += "\n袙胁械写懈褌械 薪邪蟹胁邪薪懈械 锌褉芯屑芯泻芯写邪 写谢褟 褍写邪谢械薪懈褟:"
    
    await query.edit_message_text(promos_text, parse_mode=ParseMode.HTML)

async def admin_promo_list_handler(query):
    promos_text = "馃搵 <b>袙褋械 锌褉芯屑芯泻芯写褘:</b>\n\n"
    
    if not db.promocodes:
        promos_text += "袧械褌 邪泻褌懈胁薪褘褏 锌褉芯屑芯泻芯写芯胁"
    else:
        for code, data in db.promocodes.items():
            used = len(data.get('used_by', []))
            total_uses = data.get('uses', 1)
            remaining = total_uses - used
            promos_text += f"鈥� <b>{code}</b>\n"
            promos_text += f"  馃挵 {format_number(data['amount'])} Vscoin\n"
            promos_text += f"  馃懃 袨褋褌邪谢芯褋褜 懈褋锌芯谢褜蟹芯胁邪薪懈泄: {remaining}/{total_uses}\n\n"
    
    keyboard = [[InlineKeyboardButton("鈼�锔� 袧邪蟹邪写", callback_data="admin_promos_back")]]
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    await query.edit_message_text(promos_text, parse_mode=ParseMode.HTML, reply_markup=reply_markup)

async def handle_admin_promo_actions(update: Update, context: ContextTypes.DEFAULT_TYPE):
    user = update.effective_user
    text = update.message.text.strip()
    
    if 'admin_action' not in context.user_data:
        return
    
    action = context.user_data['admin_action']
    
    if action['type'] == 'create_promo':
        parts = text.split()
        if len(parts) < 3:
            await update.message.reply_text("鉂� 袧械胁械褉薪褘泄 褎芯褉屑邪褌. 袠褋锌芯谢褜蟹褍泄褌械: 袧邪蟹胁邪薪懈械 小褍屑屑邪 袣芯谢懈褔械褋褌胁芯")
            return
        
        code = parts[0].upper()
        try:
            amount = parse_bet(parts[1])
            uses = int(parts[2])
        except:
            await update.message.reply_text("鉂� 袧械胁械褉薪褘泄 褎芯褉屑邪褌 褋褍屑屑褘 懈谢懈 泻芯谢懈褔械褋褌胁邪")
            return
        
        if code in db.promocodes:
            await update.message.reply_text("鉂� 袩褉芯屑芯泻芯写 褋 褌邪泻懈屑 薪邪蟹胁邪薪懈械屑 褍卸械 褋褍褖械褋褌胁褍械褌")
            return
        
        db.add_promocode(code, amount, uses)
        
        await update.message.reply_text(
            f"鉁� 袩褉芯屑芯泻芯写 褍褋锌械褕薪芯 褋芯蟹写邪薪!\n\n"
            f"馃帿 袧邪蟹胁邪薪懈械: <code>{code}</code>\n"
            f"馃挵 小褍屑屑邪: {format_number(amount)} Vscoin\n"
            f"馃懃 袠褋锌芯谢褜蟹芯胁邪薪懈泄: {uses}\n\n"
            f"袩芯谢褜蟹芯胁邪褌械谢懈 屑芯谐褍褌 邪泻褌懈胁懈褉芯胁邪褌褜 械谐芯 泻芯屑邪薪写芯泄: <code>锌褉芯屑芯 {code}</code>",
            parse_mode=ParseMode.HTML
        )
    
    elif action['type'] == 'delete_promo':
        code = text.upper()
        
        if code in db.promocodes:
            del db.promocodes[code]
            db.save()
            await update.message.reply_text(f"鉁� 袩褉芯屑芯泻芯写 {code} 褍褋锌械褕薪芯 褍写邪谢械薪!")
        else:
            await update.message.reply_text("鉂� 袩褉芯屑芯泻芯写 薪械 薪邪泄写械薪")
    
    del context.user_data['admin_action']

async def admin_stats_panel(query, context):
    total_users = len(db.data)
    
    active_users = 0
    total_balance = 0
    total_lost = 0
    
    ten_minutes_ago = datetime.datetime.now() - datetime.timedelta(minutes=10)
    
    for user_data in db.data.values():
        total_balance += user_data.get('balance', 0)
        total_lost += user_data.get('lost_amount', 0)
        
        if user_data.get('last_bonus'):
            last_active = datetime.datetime.strptime(user_data['last_bonus'], "%Y-%m-%d %H:%M:%S")
            if last_active > ten_minutes_ago:
                active_users += 1
    
    stats_text = (
        "馃搳 <b>小褌邪褌懈褋褌懈泻邪 斜芯褌邪</b>\n\n"
        f"馃懃 <b>袙褋械谐芯 锌芯谢褜蟹芯胁邪褌械谢械泄:</b> {total_users}\n"
        f"馃幃 <b>小械泄褔邪褋 懈谐褉邪褞褌 (蟹邪 10 屑懈薪):</b> {active_users}\n"
        f"馃挵 <b>袨斜褖懈泄 斜邪谢邪薪褋 锌芯谢褜蟹芯胁邪褌械谢械泄:</b> {format_number(total_balance)} Vscoin\n"
        f"馃搲 <b>袙褋械谐芯 锌褉芯懈谐褉邪薪芯:</b> {format_number(total_lost)} Vscoin\n"
        f"馃晵 <b>袩芯褋谢械写薪械械 芯斜薪芯胁谢械薪懈械:</b> {datetime.datetime.now().strftime('%d.%m.%Y %H:%M')}\n"
        f"馃敡 <b>小褌邪褌褍褋 斜芯褌邪:</b> {'馃煝 袙泻谢褞褔械薪' if BOT_SETTINGS['enabled'] else '馃敶 袙褘泻谢褞褔械薪'}\n"
        f"馃搮 <b>袩芯褋谢械写薪懈泄 锌械褉械蟹邪锌褍褋泻:</b> {BOT_SETTINGS['last_restart']}"
    )
    
    keyboard = [
        [InlineKeyboardButton("馃攧 袨斜薪芯胁懈褌褜", callback_data="admin_stats")],
        [InlineKeyboardButton("鈼�锔� 袧邪蟹邪写", callback_data="admin_back")]
    ]
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    await query.edit_message_text(stats_text, parse_mode=ParseMode.HTML, reply_markup=reply_markup)

async def admin_settings_panel(query):
    keyboard = [
        [InlineKeyboardButton("馃攧 袩械褉械蟹邪谐褉褍蟹懈褌褜 斜芯褌邪", callback_data="admin_settings_restart")],
        [InlineKeyboardButton("馃敶 袙褘泻谢褞褔懈褌褜 斜芯褌", callback_data="admin_settings_disable")] if BOT_SETTINGS['enabled'] else 
        [InlineKeyboardButton("馃煝 袙泻谢褞褔懈褌褜 斜芯褌", callback_data="admin_settings_enable")],
        [InlineKeyboardButton("馃棏锔� 校写邪谢懈褌褜 写邪薪薪褘械 懈谐褉芯泻芯胁", callback_data="admin_settings_clear")],
        [InlineKeyboardButton("鈼�锔� 袧邪蟹邪写", callback_data="admin_back")]
    ]
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    status = "馃煝 袙泻谢褞褔械薪" if BOT_SETTINGS['enabled'] else "馃敶 袙褘泻谢褞褔械薪"
    
    await query.edit_message_text(
        f"鈿欙笍 <b>袧邪褋褌褉芯泄泻懈 斜芯褌邪</b>\n\n"
        f"孝械泻褍褖懈泄 褋褌邪褌褍褋: {status}\n"
        f"袩芯褋谢械写薪懈泄 锌械褉械蟹邪锌褍褋泻: {BOT_SETTINGS['last_restart']}\n\n"
        f"袙褘斜械褉懈褌械 写械泄褋褌胁懈械:",
        parse_mode=ParseMode.HTML,
        reply_markup=reply_markup
    )

async def admin_settings_handler(query, context):
    action = query.data.split('_')[2]
    
    if action == 'restart':
        BOT_SETTINGS['last_restart'] = datetime.datetime.now().strftime("%d-%m-%Y %H:%M")
        await query.edit_message_text("鉁� 袘芯褌 锌械褉械蟹邪谐褉褍卸械薪!")
        
    elif action == 'disable':
        BOT_SETTINGS['enabled'] = False
        await query.edit_message_text("馃敶 袘芯褌 胁褘泻谢褞褔械薪. 孝芯谢褜泻芯 邪写屑懈薪懈褋褌褉邪褌芯褉褘 屑芯谐褍褌 懈屑 锌芯谢褜蟹芯胁邪褌褜褋褟.")
        
    elif action == 'enable':
        BOT_SETTINGS['enabled'] = True
        await query.edit_message_text("馃煝 袘芯褌 胁泻谢褞褔械薪. 袙褋械 锌芯谢褜蟹芯胁邪褌械谢懈 屑芯谐褍褌 懈屑 锌芯谢褜蟹芯胁邪褌褜褋褟.")
        
    elif action == 'clear':
        cleared_count = 0
        for user_id, user_data in db.data.items():
            if not user_data.get('is_admin', False):
                db.data[user_id] = {
                    'user_id': user_id,
                    'username': user_data.get('username', 'Unknown'),
                    'balance': 1000,
                    'bitcoin_balance': 0,
                    'games_played': 0,
                    'wins': 0,
                    'losses': 0,
                    'won_amount': 0,
                    'lost_amount': 0,
                    'registration_date': user_data.get('registration_date', datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")),
                    'last_bonus': user_data.get('last_bonus', ''),
                    'banned': user_data.get('banned', False),
                    'ban_reason': user_data.get('ban_reason', ''),
                    'ban_until': user_data.get('ban_until', ''),
                    'is_admin': user_data.get('is_admin', False),
                    'status': user_data.get('status', '袩芯谢褜蟹芯胁邪褌械谢褜')
                }
                cleared_count += 1
        
        db.save()
        await query.edit_message_text(f"鉁� 袛邪薪薪褘械 {cleared_count} 懈谐褉芯泻芯胁 芯褔懈褖械薪褘!")

async def admin_callback_handler(update: Update, context: ContextTypes.DEFAULT_TYPE):
    query = update.callback_query
    data = query.data
    
    if data == "admin_back":
        await admin_panel_from_callback(query, context)
    
    elif data == "admin_users":
        await admin_users_panel(query, context)
    
    elif data.startswith("admin_users_page_"):
        page = int(data.split('_')[3])
        await show_users_page(query, context, page)
    
    elif data.startswith("admin_user_detail_"):
        await admin_user_detail(query, context)
    
    elif data == "admin_users_back":
        await admin_users_panel(query, context)
    
    elif data.startswith("admin_user_give_"):
        await admin_user_give(query, context)
    
    elif data.startswith("admin_user_take_"):
        await admin_user_take(query, context)
    
    elif data.startswith("admin_user_ban_"):
        await admin_user_ban(query, context)
    
    elif data.startswith("admin_user_unban_"):
        await admin_user_unban(query, context)
    
    elif data == "admin_promos":
        await admin_promos_panel(query)
    
    elif data == "admin_promo_create":
        await admin_promo_create_handler(query, context)
    
    elif data == "admin_promo_delete":
        await admin_promo_delete_handler(query, context)
    
    elif data == "admin_promo_list":
        await admin_promo_list_handler(query)
    
    elif data == "admin_promos_back":
        await admin_promos_panel(query)
    
    elif data == "admin_stats":
        await admin_stats_panel(query, context)
    
    elif data == "admin_settings":
        await admin_settings_panel(query)
    
    elif data.startswith("admin_settings_"):
        await admin_settings_handler(query, context)
    
    elif data == "admin_ads":
        fake_update = Update(update.update_id, message=query.message)
        await remove_ad_command(fake_update, context)
    
    elif data == "admin_exchange":
        fake_update = Update(update.update_id, message=query.message)
        await kurs_command(fake_update, context)
    
    elif data == "admin_credits":
        await query.answer("袣褉械写懈褌薪褘械 蟹邪褟胁泻懈 褍卸械 芯褌芯斜褉邪卸邪褞褌褋褟 胁 屑械薪褞 泻褉械写懈褌芯胁")
    
    await query.answer()

async def admin_panel_from_callback(query, context):
    keyboard = [
        [InlineKeyboardButton("馃懃 袩芯谢褜蟹芯胁邪褌械谢懈", callback_data="admin_users")],
        [InlineKeyboardButton("馃帿 校锌褉邪胁谢械薪懈械 锌褉芯屑芯泻芯写邪屑懈", callback_data="admin_promos")],
        [InlineKeyboardButton("馃摙 校锌褉邪胁谢械薪懈械 褉械泻谢邪屑芯泄", callback_data="admin_ads")],
        [InlineKeyboardButton("馃挶 校锌褉邪胁谢械薪懈械 泻褍褉褋芯屑", callback_data="admin_exchange")],
        [InlineKeyboardButton("馃挵 袣褉械写懈褌薪褘械 蟹邪褟胁泻懈", callback_data="admin_credits")],
        [InlineKeyboardButton("馃搳 小褌邪褌懈褋褌懈泻邪", callback_data="admin_stats")],
        [InlineKeyboardButton("鈿欙笍 袧邪褋褌褉芯泄泻懈", callback_data="admin_settings")]
    ]
    
    reply_markup = InlineKeyboardMarkup(keyboard)
    
    await query.edit_message_text(
        "馃洜 <b>袩邪薪械谢褜 邪写屑懈薪懈褋褌褉邪褌芯褉邪</b>\n\n"
        "袙褘斜械褉懈褌械 褉邪蟹写械谢 写谢褟 褍锌褉邪胁谢械薪懈褟:",
        parse_mode=ParseMode.HTML,
        reply_markup=reply_markup
    )

async def give_money_admin(update: Update, context: ContextTypes.DEFAULT_TYPE):
    user = update.effective_user
    user_data = db.get_user(user.id)
    
    if not user_data.get('is_admin', False) and user.id not in ADMIN_IDS:
        await update.message.reply_text("鉂� 校 胁邪褋 薪械褌 锌褉邪胁 写谢褟 胁褘锌芯谢薪械薪懈褟 褝褌芯泄 泻芯屑邪薪写褘")
        return
    
    if len(context.args) < 2:
        await update.message.reply_text("袠褋锌芯谢褜蟹芯胁邪薪懈械: /givemod [@username] [褋褍屑屑邪]")
        return
    
    username = context.args[0].replace('@', '')
    try:
        amount = parse_bet(context.args[1])
    except:
        await update.message.reply_text("袧械胁械褉薪褘泄 褎芯褉屑邪褌 褋褍屑屑褘")
        return
    
    receiver_id = None
    for uid, data in db.data.items():
        if data.get('username', '').lower() == username.lower():
            receiver_id = uid
            break
    
    if not receiver_id:
        if username.isdigit():
            receiver_id = username
        else:
            await update.message.reply_text("鉂� 袩芯谢褜蟹芯胁邪褌械谢褜 薪械 薪邪泄写械薪")
            return
    
    receiver_data = db.get_user(int(receiver_id))
    receiver_data['balance'] += amount
    
    db.update_user(int(receiver_id), receiver_data)
    
    await update.message.reply_text(
        f"鉁� 袙褘写邪薪芯 {format_number(amount)} Vscoin 锌芯谢褜蟹芯胁邪褌械谢褞 {receiver_data.get('username', 'Unknown')}\n"
        f"馃挵 袧芯胁褘泄 斜邪谢邪薪褋: {format_number(receiver_data['balance'])} Vscoin"
    )

async def take_money_admin(update: Update, context: ContextTypes.DEFAULT_TYPE):
    user = update.effective_user
    user_data = db.get_user(user.id)
    
    if not user_data.get('is_admin', False) and user.id not in ADMIN_IDS:
        await update.message.reply_text("鉂� 校 胁邪褋 薪械褌 锌褉邪胁 写谢褟 胁褘锌芯谢薪械薪懈褟 褝褌芯泄 泻芯屑邪薪写褘")
        return
    
    if len(context.args) < 2:
        await update.message.reply_text("袠褋锌芯谢褜蟹芯胁邪薪懈械: /nogive [@username] [褋褍屑屑邪]")
        return
    
    username = context.args[0].replace('@', '')
    try:
        amount = parse_bet(context.args[1])
    except:
        await update.message.reply_text("袧械胁械褉薪褘泄 褎芯褉屑邪褌 褋褍屑屑褘")
        return
    
    receiver_id = None
    for uid, data in db.data.items():
        if data.get('username', '').lower() == username.lower():
            receiver_id = uid
            break
    
    if not receiver_id:
        if username.isdigit():
            receiver_id = username
        else:
            await update.message.reply_text("鉂� 袩芯谢褜蟹芯胁邪褌械谢褜 薪械 薪邪泄写械薪")
            return
    
    receiver_data = db.get_user(int(receiver_id))
    
    if receiver_data['balance'] < amount:
        amount = receiver_data['balance']
    
    receiver_data['balance'] -= amount
    db.update_user(int(receiver_id), receiver_data)
    
    await update.message.reply_text(
        f"鉁� 袠蟹褗褟褌芯 {format_number(amount)} Vscoin 褍 锌芯谢褜蟹芯胁邪褌械谢褟 {receiver_data.get('username', 'Unknown')}\n"
        f"馃挵 袧芯胁褘泄 斜邪谢邪薪褋: {format_number(receiver_data['balance'])} Vscoin"
    )

async def broadcast_command(update: Update, context: ContextTypes.DEFAULT_TYPE):
    user = update.effective_user
    user_data = db.get_user(user.id)
    
    if not user_data.get('is_admin', False) and user.id not in ADMIN_IDS:
        await update.message.reply_text("鉂� 校 胁邪褋 薪械褌 锌褉邪胁 写谢褟 胁褘锌芯谢薪械薪懈褟 褝褌芯泄 泻芯屑邪薪写褘")
        return
    
    if len(context.args) < 1:
        await update.message.reply_text("袠褋锌芯谢褜蟹芯胁邪薪懈械: /t [褋芯芯斜褖械薪懈械]")
        return
    
    message = ' '.join(context.args)
    total_users = len(db.data)
    success = 0
    failed = 0
    
    for user_id in db.data:
        try:
            await context.bot.send_message(chat_id=user_id, text=message)
            success += 1
        except Exception as e:
            failed += 1
    
    await update.message.reply_text(
        f"鉁� 袪邪褋褋褘谢泻邪 蟹邪胁械褉褕械薪邪!\n"
        f"袙褋械谐芯 锌芯谢褜蟹芯胁邪褌械谢械泄: {total_users}\n"
        f"校褋锌械褕薪芯: {success}\n"
        f"袧械 褍写邪谢芯褋褜: {failed}"
    )
async def give_bitcoin_command(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """Команда /выдатьбиткоин для администрации"""
    user = update.effective_user
    user_data = db.get_user(user.id)
    
    # Проверка на администратора
    if not user_data.get('is_admin', False):
        await update.message.reply_text(
            "❌ У вас нет прав для использования этой команды!",
            parse_mode=ParseMode.HTML
        )
        return
    
    # Проверка аргументов
    if len(context.args) < 2:
        await update.message.reply_text(
            "📝 <b>Использование:</b>\n"
            "/выдатьбиткоин [ID/@username] [количество]\n\n"
            "<b>Примеры:</b>\n"
            "<code>/выдатьбиткоин 123456789 10</code>\n"
            "<code>/выдатьбиткоин @username 5</code>\n"
            "<code>/выдатьбиткоин all 100</code> - всем игрокам\n\n"
            "💡 <i>Используйте 'all' чтобы выдать всем игрокам</i>",
            parse_mode=ParseMode.HTML
        )
        return
    
    target = context.args[0]
    amount_text = context.args[1]
    
    try:
        amount = int(amount_text)
        if amount <= 0:
            await update.message.reply_text("❌ Количество должно быть больше 0!")
            return
    except ValueError:
        await update.message.reply_text("❌ Неверное количество биткоинов!")
        return
    
    admin_link = f'<a href="tg://user?id={user.id}">{user.full_name}</a>'
    
    # Если выдать всем игрокам
    if target.lower() == 'all':
        count = 0
        total_given = 0
        
        for user_id_str, target_data in db.data['users'].items():
            # Пропускаем администраторов и хелперов (по желанию)
            if target_data.get('is_admin', False):
                continue
                
            target_id = int(user_id_str)
            target_data['bitcoin_balance'] = target_data.get('bitcoin_balance', 0) + amount
            db.update_user(target_id, target_data)
            count += 1
            total_given += amount
            
            # Уведомление пользователю
            try:
                await context.bot.send_message(
                    chat_id=target_id,
                    text=f"🎁 <b>Вам выдано {amount} биткоинов!</b>\n\n"
                         f"Администратор: {admin_link}\n"
                         f"Текущий баланс: {target_data.get('bitcoin_balance', 0)} биткоинов",
                    parse_mode=ParseMode.HTML
                )
            except:
                pass  # Если не можем отправить сообщение
        
        await update.message.reply_text(
            f"✅ <b>Биткоины успешно выданы всем игрокам!</b>\n\n"
            f"👥 Игроков: {count}\n"
            f"🎁 Каждому: {amount} биткоинов\n"
            f"📊 Всего выдано: {total_given} биткоинов",
            parse_mode=ParseMode.HTML
        )
        return
    
    # Поиск игрока по ID или username
    target_user = None
    target_id = None
    target_username = None
    
    # Если это ID
    if target.isdigit():
        target_id = int(target)
        if str(target_id) in db.data['users']:
            target_user = db.get_user(target_id)
    else:
        # Если это username (с @ или без)
        username = target.replace('@', '').lower()
        
        # Ищем по username в базе
        for user_id_str, user_data in db.data['users'].items():
            if user_data.get('username', '').lower() == username:
                target_id = int(user_id_str)
                target_user = user_data
                break
        
        # Если не нашли в базе, пытаемся получить через Telegram API
        if not target_user:
            try:
                # Пробуем получить пользователя по username
                target_chat = await context.bot.get_chat(f'@{username}')
                target_id = target_chat.id
                target_user = db.get_user(target_id)
            except Exception as e:
                await update.message.reply_text(
                    f"❌ Не удалось найти пользователя '{target}'\n"
                    f"Ошибка: {str(e)}"
                )
                return
    
    if not target_user:
        await update.message.reply_text("❌ Пользователь не найден!")
        return
    
    # Выдача биткоинов конкретному игроку
    old_balance = target_user.get('bitcoin_balance', 0)
    target_user['bitcoin_balance'] = old_balance + amount
    db.update_user(target_id, target_user)
    
    target_name = target_user.get('username', f'ID: {target_id}')
    target_link = f'<a href="tg://user?id={target_id}">{target_name}</a>'
    
    # Сообщение администратору
    result_message = (
        f"✅ <b>Биткоины успешно выданы!</b>\n\n"
        f"👤 Получатель: {target_link}\n"
        f"📊 Выдано: {amount} биткоинов\n"
        f"💰 Было: {old_balance} биткоинов\n"
        f"💳 Стало: {target_user['bitcoin_balance']} биткоинов\n\n"
        f"👨‍💼 Администратор: {admin_link}"
    )
    
    await update.message.reply_text(result_message, parse_mode=ParseMode.HTML)
    
    # Уведомление получателю
    try:
        await context.bot.send_message(
            chat_id=target_id,
            text=f"🎁 <b>Вам выдано {amount} биткоинов!</b>\n\n"
                 f"Администратор: {admin_link}\n"
                 f"📊 Выдано: {amount} биткоинов\n"
                 f"💰 Текущий баланс: {target_user['bitcoin_balance']} биткоинов",
            parse_mode=ParseMode.HTML
        )
    except Exception as e:
        await update.message.reply_text(
            f"✅ Биткоины выданы, но не удалось отправить уведомление пользователю.\n"
            f"Ошибка: {str(e)}"
        )

# Добавьте эту команду в обработчики в функции main():
async def handle_text_helper(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """袨斜褉邪斜芯褌褔懈泻 褌械泻褋褌芯胁褘褏 泻芯屑邪薪写 写谢褟 锌芯屑芯褖薪懈泻芯胁"""
    user = update.effective_user
    user_data = db.get_user(user.id)
    text = update.message.text.strip()
    
    # 袩褉芯胁械褉褟械屑 锌褉邪胁邪 锌芯谢褜蟹芯胁邪褌械谢褟
    helper_rank = user_data.get('helper_rank', 0)
    is_admin = user_data.get('is_admin', False)
    
    if not (helper_rank >= 3 or is_admin):
        return  # 袧械写芯褋褌邪褌芯褔薪芯 锌褉邪胁
    
    # 袩褉芯胁械褉褟械屑, 芯卸懈写邪械屑 谢懈 屑褘 褋芯蟹写邪薪懈械 锌褉芯屑芯泻芯写邪
    if 'awaiting_promo_data' in context.user_data and context.user_data['awaiting_promo_data']:
        try:
            # 袪邪蟹斜懈褉邪械屑 胁胁芯写 锌芯谢褜蟹芯胁邪褌械谢褟: 泻芯写 褋褍屑屑邪 泻芯谢-胁芯_邪泻褌懈胁邪褑懈泄
            parts = text.split()
            
            if len(parts) != 3:
                await update.message.reply_text(
                    "鉂� 袧械胁械褉薪褘泄 褎芯褉屑邪褌!\n\n"
                    "袠褋锌芯谢褜蟹芯胁邪薪懈械: <code>袣袨袛 小校袦袦袗 袣袨袥-袙袨_袗袣孝袠袙袗笑袠袡</code>\n\n"
                    "袩褉懈屑械褉: <code>PROMO2024 5000 5</code>\n"
                    "小芯蟹写邪褋褌 锌褉芯屑芯泻芯写 PROMO2024 褋 薪邪谐褉邪写芯泄 5000 Vscoin 薪邪 5 邪泻褌懈胁邪褑懈泄",
                    parse_mode=ParseMode.HTML
                )
                return
            
            promo_code = parts[0].upper()
            amount = int(parts[1])
            uses = int(parts[2])
            
            # 袩褉芯胁械褉褟械屑 胁邪谢懈写薪芯褋褌褜 写邪薪薪褘褏
            if amount <= 0:
                await update.message.reply_text("鉂� 小褍屑屑邪 写芯谢卸薪邪 斜褘褌褜 锌芯谢芯卸懈褌械谢褜薪芯泄!")
                return
            
            if uses <= 0:
                await update.message.reply_text("鉂� 袣芯谢懈褔械褋褌胁芯 邪泻褌懈胁邪褑懈泄 写芯谢卸薪芯 斜褘褌褜 锌芯谢芯卸懈褌械谢褜薪褘屑!")
                return
            
            # 袩褉芯胁械褉褟械屑, 薪械 褋褍褖械褋褌胁褍械褌 谢懈 褍卸械 褌邪泻芯泄 锌褉芯屑芯泻芯写
            all_promocodes = db.get_all_promocodes()
            if promo_code in all_promocodes:
                await update.message.reply_text(
                    f"鉂� 袩褉芯屑芯泻芯写 <b>{promo_code}</b> 褍卸械 褋褍褖械褋褌胁褍械褌!",
                    parse_mode=ParseMode.HTML
                )
                return
            
            # 小芯蟹写邪械屑 锌褉芯屑芯泻芯写
            db.add_promocode(promo_code, amount, uses)
            
            # 袥芯谐懈褉褍械屑 写械泄褋褌胁懈械
            db.log_helper_action(
                user.id,
                "小芯蟹写邪薪懈械 锌褉芯屑芯泻芯写邪",
                f"小芯蟹写邪谢 锌褉芯屑芯泻芯写 {promo_code}: {amount} Vscoin, {uses} 邪泻褌懈胁邪褑懈泄"
            )
            
            # 袨褌锌褉邪胁谢褟械屑 锌芯写褌胁械褉卸写械薪懈械
            await update.message.reply_text(
                f"鉁� <b>袩褉芯屑芯泻芯写 褍褋锌械褕薪芯 褋芯蟹写邪薪!</b>\n\n"
                f"馃帿 <b>袧邪蟹胁邪薪懈械:</b> <code>{promo_code}</code>\n"
                f"馃挵 <b>袙芯蟹薪邪谐褉邪卸写械薪懈械:</b> {format_number(amount)} Vscoin\n"
                f"馃敘 <b>袗泻褌懈胁邪褑懈泄:</b> {uses}\n\n"
                f"馃摑 <i>效褌芯 斜褘 邪泻褌懈胁懈褉芯胁邪褌褜 械谐芯 薪邪锌懈褕懈褌械 <code>锌褉芯屑芯 {promo_code}</code></i>",
                parse_mode=ParseMode.HTML
            )
            
            # 小斜褉邪褋褘胁邪械屑 褋芯褋褌芯褟薪懈械
            del context.user_data['awaiting_promo_data']
            
        except ValueError:
            await update.message.reply_text(
                "鉂� 袧械胁械褉薪褘泄 褎芯褉屑邪褌 褔懈褋械谢!\n"
                "校斜械写懈褌械褋褜 褔褌芯 褋褍屑屑邪 懈 泻芯谢懈褔械褋褌胁芯 邪泻褌懈胁邪褑懈泄 - 褑械谢褘械 褔懈褋谢邪.\n\n"
                "袩褉懈屑械褉: <code>PROMO2024 5000 5</code>",
                parse_mode=ParseMode.HTML
            )
        except Exception as e:
            print(f"袨褕懈斜泻邪 褋芯蟹写邪薪懈褟 锌褉芯屑芯泻芯写邪: {e}")
            await update.message.reply_text("鉂� 袨褕懈斜泻邪 锌褉懈 褋芯蟹写邪薪懈懈 锌褉芯屑芯泻芯写邪. 袩芯锌褉芯斜褍泄褌械 褋薪芯胁邪.")
    
    # 袨斜褉邪斜芯褌泻邪 写褉褍谐懈褏 褌械泻褋褌芯胁褘褏 泻芯屑邪薪写 锌芯屑芯褖薪懈泻芯胁
    elif text.lower().startswith('斜邪薪 '):
        # 袨斜褉邪斜芯褌泻邪 泻芯屑邪薪写 斜邪薪邪 褔械褉械蟹 褌械泻褋褌
        await handle_ban_text_command(update, context, user_data)
    
    elif text.lower().startswith('褉邪蟹斜邪薪 '):
        # 袨斜褉邪斜芯褌泻邪 泻芯屑邪薪写 褉邪蟹斜邪薪邪 褔械褉械蟹 褌械泻褋褌
        await handle_unban_text_command(update, context, user_data)
    
    elif text.lower().startswith('泻褉械写懈褌 '):
        # 袨斜褉邪斜芯褌泻邪 泻褉械写懈褌薪褘褏 蟹邪褟胁芯泻 褔械褉械蟹 褌械泻褋褌
        await handle_credit_text_command(update, context, user_data)
    
    # 袛芯斜邪胁褜褌械 蟹写械褋褜 写褉褍谐懈械 褌械泻褋褌芯胁褘械 泻芯屑邪薪写褘 写谢褟 锌芯屑芯褖薪懈泻芯胁


async def create_promocode_prompt(query, context: ContextTypes.DEFAULT_TYPE):
    """袟邪锌褉芯褋 写邪薪薪褘褏 写谢褟 褋芯蟹写邪薪懈褟 锌褉芯屑芯泻芯写邪"""
    await query.edit_message_text(
        "馃帿 <b>小芯蟹写邪薪懈械 锌褉芯屑芯泻芯写邪</b>\n\n"
        "馃摑 <b>肖芯褉屑邪褌:</b> <code>袣袨袛 小校袦袦袗 袣袨袥-袙袨_袗袣孝袠袙袗笑袠袡</code>\n\n"
        "馃搵 <b>袩褉懈屑械褉:</b>\n"
        "<code>PROMO2024 5000 5</code>\n\n"
        "小芯蟹写邪褋褌 锌褉芯屑芯泻芯写 PROMO2024 褋 薪邪谐褉邪写芯泄 5000 Vscoin 薪邪 5 邪泻褌懈胁邪褑懈泄.\n\n"
        "鉁忥笍 <i>袨褌锌褉邪胁褜褌械 写邪薪薪褘械 胁 芯写薪芯屑 褋芯芯斜褖械薪懈懈:</i>",
        parse_mode=ParseMode.HTML
    )
    
    # 校褋褌邪薪邪胁谢懈胁邪械屑 褋芯褋褌芯褟薪懈械 芯卸懈写邪薪懈褟 写邪薪薪褘褏 锌褉芯屑芯泻芯写邪
    context.user_data['awaiting_promo_data'] = True
    
# ==================== 小袨袙袦袝些袝袧袧袗携 肖校袧袣笑袠携 袨袘袪袗袘袨孝袣袠 孝袝袣小孝袗 ====================

async def cancel_command(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """袣芯屑邪薪写邪 /cancel 写谢褟 芯褌屑械薪褘 褌械泻褍褖械谐芯 写械泄褋褌胁懈褟"""
    user = update.effective_user
    
    # 袨褔懈褖邪械屑 胁褋械 褋芯褋褌芯褟薪懈褟 锌芯谢褜蟹芯胁邪褌械谢褟
    keys_to_delete = []
    
    # 袠褖械屑 胁褋械 泻谢褞褔懈 褋胁褟蟹邪薪薪褘械 褋 褝褌懈屑 锌芯谢褜蟹芯胁邪褌械谢械屑
    for key in list(context.user_data.keys()):
        if str(user.id) in str(key):
            keys_to_delete.append(key)
    
    # 校写邪谢褟械屑 薪邪泄写械薪薪褘械 泻谢褞褔懈
    for key in keys_to_delete:
        del context.user_data[key]
    
    # 孝邪泻卸械 芯褔懈褖邪械屑 芯斜褖懈械 褋芯褋褌芯褟薪懈褟
    general_states = [
        'awaiting_business_withdraw',
        'awaiting_deposit_amount',
        'awaiting_withdraw_amount',
        'awaiting_credit_amount',
        'awaiting_credit_term',
        'awaiting_ban_request',
        'awaiting_unban',
        'awaiting_promo',
        'awaiting_helper_bonus',
        'admin_action',
        'withdraw_user_id',
        'ban_user_id',
        'unban_user_id',
        'promo_user_id',
        'bonus_helper_id',
        'deposit_user_id'
    ]
    
    for state in general_states:
        if state in context.user_data:
            del context.user_data[state]
    
    await update.message.reply_text(
        "鉁� 袙褋械 邪泻褌懈胁薪褘械 写械泄褋褌胁懈褟 芯褌屑械薪械薪褘",
        parse_mode=ParseMode.HTML
    )

# 袠 胁 芯褋薪芯胁薪芯屑 泻芯写械 写芯斜邪胁褜褌械 芯斜褉邪斜芯褌褔懈泻:


async def handle_text(update: Update, context: ContextTypes.DEFAULT_TYPE):
    """袨斜褉邪斜芯褌褔懈泻 褌械泻褋褌芯胁褘褏 褋芯芯斜褖械薪懈泄 (泻芯屑邪薪写褘 斜械蟹 褋谢械褕邪 懈 褉褍褋褋泻懈械 褋谢械薪谐懈)"""
    user = update.effective_user
    message = update.message
    text = message.text.strip().lower() if message.text else ""
    
    # 袝褋谢懈 褌械泻褋褌 锌褍褋褌芯泄
    if not text:
        return
    
    # 袩芯谢褍褔邪械屑 写邪薪薪褘械 锌芯谢褜蟹芯胁邪褌械谢褟
    user_data = db.get_user(user.id)
    
    
    
    # ============ 1. 小袧袗效袗袥袗 袩袪袨袙袝袪携袝袦 小袨小孝袨携袧袠携 袙袙袨袛袗 (褋邪屑芯械 胁邪卸薪芯械!) ============
    
    # 1.1. 袩邪褉芯谢褜 写谢褟 邪泻褌懈胁邪褑懈懈 褔械泻邪
    if f'check_activate_password_{user.id}' in context.user_data:
        check_data = context.user_data[f'check_activate_password_{user.id}']
        check_id = check_data['check_id']
        
        check_info = db.get_check(check_id)
        if not check_info:
            del context.user_data[f'check_activate_password_{user.id}']
            await update.message.reply_text("鉂� 效械泻 薪械 薪邪泄写械薪")
            return
        
        # 袩褉芯胁械褉褟械屑 锌邪褉芯谢褜
        if check_info['password'] != text:
            await update.message.reply_text(
                "鉂� 袧械胁械褉薪褘泄 锌邪褉芯谢褜!\n"
                "袩芯锌褉芯斜褍泄褌械 褋薪芯胁邪 懈谢懈 胁胁械写懈褌械 /cancel 写谢褟 芯褌屑械薪褘",
                parse_mode=ParseMode.HTML
            )
            return
        
        # 袗泻褌懈胁懈褉褍械屑 褔械泻
        success, message_text = db.activate_check(check_id, user.id, text)
        
        if success:
            del context.user_data[f'check_activate_password_{user.id}']
            user_data = db.get_user(user.id)
            user_link = f'<a href="tg://user?id={user.id}">{user.full_name}</a>'
            
            await update.message.reply_text(
                f"鉁� {user_link}, 胁褘 褍褋锌械褕薪芯 邪泻褌懈胁懈褉芯胁邪谢懈 褔械泻!\n"
                f"馃挵 袩芯谢褍褔械薪芯: {format_number(check_info['amount'])} VsCoin\n"
                f"馃挸 袙邪褕 斜邪谢邪薪褋: {format_number(user_data['balance'])} VsCoin",
                parse_mode=ParseMode.HTML
            )
        else:
            await update.message.reply_text(f"鉂� {message_text}")
        return
    
    # 1.2. 袙胁芯写 写邪薪薪褘褏 写谢褟 褋芯蟹写邪薪懈褟/褉械写邪泻褌懈褉芯胁邪薪懈褟 褔械泻芯胁
    if f'check_input_{user.id}' in context.user_data:
        input_type = context.user_data[f'check_input_{user.id}']
        
        if input_type == 'amount':
            # 袨斜褉邪斜芯褌泻邪 胁胁芯写邪 褋褍屑屑褘 褔械泻邪
            try:
                user_data = db.get_user(user.id)
                amount = parse_bet(text, user_data['balance'])
                
                if amount < MIN_CHECK_AMOUNT:
                    await update.message.reply_text(
                        f"鉂� 袦懈薪懈屑邪谢褜薪邪褟 褋褍屑屑邪: {MIN_CHECK_AMOUNT} Vscoin"
                    )
                    return
                
                if amount > MAX_CHECK_AMOUNT:
                    await update.message.reply_text(
                        f"鉂� 袦邪泻褋懈屑邪谢褜薪邪褟 褋褍屑屑邪: {format_number(MAX_CHECK_AMOUNT)} Vscoin"
                    )
                    return
                
                if amount > user_data['balance']:
                    await update.message.reply_text(
                        f"鉂� 袧械写芯褋褌邪褌芯褔薪芯 褋褉械写褋褌胁! 袛芯褋褌褍锌薪芯: {format_number(user_data['balance'])} Vscoin"
                    )
                    return
                
                # 袪邪褋褋褔懈褌褘胁邪械屑 屑邪泻褋懈屑邪谢褜薪芯械 泻芯谢懈褔械褋褌胁芯 邪泻褌懈胁邪褑懈泄
                max_activations_by_limit = 1000000 // amount
                max_activations_by_balance = user_data['balance'] // amount
                max_activations = min(max_activations_by_limit, max_activations_by_balance)
                
                if max_activations < 1:
                    await update.message.reply_text("鉂� 袧械写芯褋褌邪褌芯褔薪芯 褋褉械写褋褌胁 写谢褟 褋芯蟹写邪薪懈褟 褔械泻邪")
                    return
                
                # 小芯褏褉邪薪褟械屑 褋褍屑屑褍 胁 context
                if f'check_create_{user.id}' not in context.user_data:
                    context.user_data[f'check_create_{user.id}'] = {}
                
                context.user_data[f'check_create_{user.id}']['amount'] = amount
                
                # 袣薪芯锌泻懈 写谢褟 胁褘斜芯褉邪 泻芯谢懈褔械褋褌胁邪 邪泻褌懈胁邪褑懈泄
                keyboard = []
                keyboard.append([
                    InlineKeyboardButton(
                        f"1 邪泻褌懈胁邪褑懈褟 = {format_number(amount)} Vscoin", 
                        callback_data="check_act_min"
                    )
                ])
                keyboard.append([
                    InlineKeyboardButton(
                        f"{max_activations} 邪泻褌懈胁邪褑懈泄 = {format_number(amount * max_activations)} Vscoin", 
                        callback_data="check_act_max"
                    )
                ])
                keyboard.append([InlineKeyboardButton("馃敊 袧邪蟹邪写", callback_data="check_create")])
                
                reply_markup = InlineKeyboardMarkup(keyboard)
                
                # 校写邪谢褟械屑 褎谢邪谐 胁胁芯写邪
                del context.user_data[f'check_input_{user.id}']
                
                await update.message.reply_text(
                    f"鉁� <b>小校袦袦袗 袩袪袠袧携孝袗!</b>\n"
                    f"馃挵 <b>小褍屑屑邪 蟹邪 邪泻褌懈胁邪褑懈褞:</b> {format_number(amount)} Vscoin\n"
                    f"馃挸 <b>袙邪褕 斜邪谢邪薪褋:</b> {format_number(user_data['balance'])} Vscoin\n"
                    f"馃М <b>袦邪泻褋. 邪泻褌懈胁邪褑懈泄:</b> {max_activations}\n\n"
                    f"袙褘斜械褉懈褌械 泻芯谢懈褔械褋褌胁芯 邪泻褌懈胁邪褑懈泄:",
                    parse_mode=ParseMode.HTML,
                    reply_markup=reply_markup
                )
                return
                
            except Exception as e:
                print(f"袨褕懈斜泻邪 锌褉懈 芯斜褉邪斜芯褌泻械 褋褍屑屑褘 褔械泻邪: {e}")
                await update.message.reply_text("鉂� 袧械胁械褉薪褘泄 褎芯褉屑邪褌 褋褍屑屑褘!")
                return
        
        elif input_type == 'password':
            # 袨斜褉邪斜芯褌泻邪 胁胁芯写邪 锌邪褉芯谢褟 写谢褟 褔械泻邪
            check_id = context.user_data.get(f'check_setpass_{user.id}')
            if check_id:
                # 校写邪谢褟械屑 锌邪褉芯谢褜 械褋谢懈 胁胁械谢懈 0
                if text == '0':
                    password = None
                else:
                    # 袩褉芯胁械褉褟械屑 锌邪褉芯谢褜
                    if len(text) < 4 or len(text) > 20:
                        await update.message.reply_text("鉂� 袩邪褉芯谢褜 写芯谢卸械薪 褋芯写械褉卸邪褌褜 芯褌 4 写芯 20 褋懈屑胁芯谢芯胁")
                        return
                    password = text
                
                # 袨斜薪芯胁谢褟械屑 锌邪褉芯谢褜 胁 斜邪蟹械 写邪薪薪褘褏
                success = db.set_check_password(check_id, password)
                
                # 校写邪谢褟械屑 褎谢邪谐懈
                del context.user_data[f'check_input_{user.id}']
                del context.user_data[f'check_setpass_{user.id}']
                
                if success:
                    if password:
                        await update.message.reply_text(f"鉁� 袩邪褉芯谢褜 褍褋锌械褕薪芯 褍褋褌邪薪芯胁谢械薪!")
                    else:
                        await update.message.reply_text("鉁� 袩邪褉芯谢褜 褍褋锌械褕薪芯 褍写邪谢械薪!")
                else:
                    await update.message.reply_text("鉂� 袨褕懈斜泻邪 锌褉懈 褍褋褌邪薪芯胁泻械 锌邪褉芯谢褟")
                return
        
        elif input_type == 'description':
            # 袨斜褉邪斜芯褌泻邪 胁胁芯写邪 芯锌懈褋邪薪懈褟 写谢褟 褔械泻邪
            check_id = context.user_data.get(f'check_setdesc_{user.id}')
            if check_id:
                # 校写邪谢褟械屑 芯锌懈褋邪薪懈械 械褋谢懈 胁胁械谢懈 0
                if text == '0':
                    description = None
                else:
                    # 袩褉芯胁械褉褟械屑 芯锌懈褋邪薪懈械
                    if len(text) > 100:
                        await update.message.reply_text("鉂� 袨锌懈褋邪薪懈械 薪械 屑芯卸械褌 锌褉械胁褘褕邪褌褜 100 褋懈屑胁芯谢芯胁")
                        return
                    description = text
                
                # 袨斜薪芯胁谢褟械屑 芯锌懈褋邪薪懈械 胁 斜邪蟹械 写邪薪薪褘褏
                success = db.set_check_description(check_id, description)
                
                # 校写邪谢褟械屑 褎谢邪谐懈
                del context.user_data[f'check_input_{user.id}']
                del context.user_data[f'check_setdesc_{user.id}']
                
                if success:
                    if description:
                        await update.message.reply_text(f"鉁� 袨锌懈褋邪薪懈械 褍褋锌械褕薪芯 写芯斜邪胁谢械薪芯!")
                    else:
                        await update.message.reply_text("鉁� 袨锌懈褋邪薪懈械 褍褋锌械褕薪芯 褍写邪谢械薪芯!")
                else:
                    await update.message.reply_text("鉂� 袨褕懈斜泻邪 锌褉懈 写芯斜邪胁谢械薪懈懈 芯锌懈褋邪薪懈褟")
                return
    
    # 1.3. 小芯褋褌芯褟薪懈褟 写谢褟 邪写屑懈薪芯胁/褏械谢锌械褉芯胁
    if context.user_data.get('awaiting_ban_request') and context.user_data.get('ban_user_id') == user.id:
        await process_ban_request(update, context, text)
        return
    
    if context.user_data.get('awaiting_unban') and context.user_data.get('unban_user_id') == user.id:
        await process_unban_request(update, context, text)
        return
    
    if context.user_data.get('awaiting_promo') and context.user_data.get('promo_user_id') == user.id:
        await process_promo_request(update, context, text)
        return
    
    if context.user_data.get('awaiting_helper_bonus') and context.user_data.get('bonus_helper_id') == user.id:
        await process_helper_bonus(update, context, text)
        return
    
    # 1.4. 小芯褋褌芯褟薪懈褟 写谢褟 斜懈蟹薪械褋邪
    if context.user_data.get('awaiting_business_withdraw') and context.user_data.get('withdraw_user_id') == user.id:
        await handle_business_withdraw(update, context)
        return
    
    # 1.5. 小芯褋褌芯褟薪懈褟 写谢褟 斜邪薪泻邪
    if context.user_data.get('awaiting_deposit_amount'):
        await handle_deposit_text(update, context)
        return
    
    if context.user_data.get('awaiting_withdraw_amount'):
        await handle_deposit_text(update, context)
        return
    
    if context.user_data.get('awaiting_credit_amount'):
        await handle_bank_text(update, context)
        return
    
    if context.user_data.get('awaiting_credit_term'):
        await handle_bank_text(update, context)
        return
    
    # 1.6. 小芯褋褌芯褟薪懈褟 写谢褟 邪写屑懈薪褋泻懈褏 写械泄褋褌胁懈泄
    if 'admin_action' in context.user_data:
        if context.user_data['admin_action']['type'] in ['give', 'take', 'ban']:
            await handle_admin_user_actions(update, context)
            return
        elif context.user_data['admin_action']['type'] in ['create_promo', 'delete_promo']:
            await handle_admin_promo_actions(update, context)
            return
    
    # ============ 2. 袩袨孝袨袦 袩袪袨袙袝袪携袝袦 袪校小小袣袠袝 袣袨袦袗袧袛蝎 ============
    
    # 袨褋薪芯胁薪褘械 泻芯屑邪薪写褘 锌芯谢褜蟹芯胁邪褌械谢褟
    if text in ['斜', '斜邪谢邪薪褋', 'balance']:
        await balance(update, context)
        return
    elif text == '懈谐褉褘':
        await game_command(update, context)
        return
    elif text == '锌褉芯褎懈谢褜':
        await profile(update, context)
        return
    elif text == '斜芯薪褍褋':
        await bonus(update, context)
        return
    elif text == '褌芯锌':
        await top(update, context)
        return
    elif text == '锌芯屑芯褖褜':
        await help_command(update, context)
        return
    elif text == '褋褌邪褉褌':
        await start(update, context)
        return
    
    # 肖懈薪邪薪褋芯胁褘械 泻芯屑邪薪写褘
    elif text.startswith('锌械褉械胁械褋褌懈'):
        context.args = text.split()[1:]
        await give_money(update, context)
        return
    elif text.startswith('写邪褌褜'):
        context.args = text.split()[1:]
        await give_money(update, context)
        return
    elif text.startswith('锌褉芯屑芯'):
        context.args = text.split()[1:]
        await promo_command(update, context)
        return
    elif text == '蟹邪褉邪斜芯褌邪褌褜':
        await earn_command(update, context)
        return
    elif text == '芯斜屑械薪薪懈泻':
        await exchange_command(update, context)
        return
    
    # 袘懈蟹薪械褋-泻芯屑邪薪写褘
    elif text == '斜懈蟹薪械褋':
        await business_command(update, context)
        return
    elif text.startswith('泻褍锌懈褌褜斜懈蟹薪械褋'):
        context.args = text.split()[1:]
        await buy_business_command(update, context)
        return
    elif text == '褍锌褉邪胁谢械薪懈械斜懈蟹薪械褋芯屑':
        await business_management_command(update, context)
        return
    
    # 袘邪薪泻芯胁褋泻懈械 泻芯屑邪薪写褘
    elif text == '斜邪薪泻':
        await bank_command(update, context)
        return
    elif text == '泻褉械写懈褌':
        await credit_command(update, context)
        return
    
    # 袠谐褉芯胁褘械 泻芯屑邪薪写褘
    elif text.startswith('屑懈薪褘'):
        context.args = text.split()[1:]
        if len(context.args) == 1:
            context.args.append("1")
        await mines_game(update, context)
        return
    elif text.startswith('蟹芯谢芯褌芯'):
        context.args = text.split()[1:]
        await gold_game(update, context)
        return
    elif text.startswith('褎褍褌斜芯谢'):
        context.args = text.split()[1:]
        await football_game(update, context)
        return
    elif text.startswith('斜邪褋泻械褌斜芯谢'):
        context.args = text.split()[1:]
        await basketball_game(update, context)
        return
    elif text.startswith('褉褍谢械褌泻邪'):
        context.args = text.split()[1:]
        await roulette_game(update, context)
        return
    elif text.startswith('21'):
        context.args = text.split()[1:]
        await twentyone_game(update, context)
        return
    elif text.startswith('泻芯褋褌懈'):
        context.args = text.split()[1:]
        await cubes_game(update, context)
        return
    elif text == '薪邪 胁褋械':
        await allin_game(update, context)
        return
    elif text.startswith('斜邪褕薪褟'):
        context.args = text.split()[1:]
        if len(context.args) == 1:
            context.args.append("1")
        await tower_game(update, context)
        return
    elif text.startswith('褏懈谢芯'):
        context.args = text.split()[1:]
        await hilo_game(update, context)
        return
    elif text.startswith('褋褍薪写褍泻'):
        context.args = text.split()[1:]
        await chest_game(update, context)
        return
    elif text.startswith('写褍褝谢褜'):
        context.args = text.split()[1:]
        await duel_game(update, context)
        return
    elif text.startswith('写邪褉褌褋'):
        context.args = text.split()[1:]
        await darts_game(update, context)
        return
    elif text.startswith('邪谢屑邪蟹褘'):
        context.args = text.split()[1:]
        await pyramid_game(update, context)
        return
    elif text.startswith('泻褉邪褕'):
        context.args = text.split()[1:]
        await crash_game(update, context)
        return
    # 袗写屑懈薪懈褋褌褉邪褌懈胁薪褘械 泻芯屑邪薪写褘 (褌芯谢褜泻芯 写谢褟 邪写屑懈薪芯胁/褏械谢锌械褉芯胁)
    elif text.startswith('邪写屑懈薪'):
        context.args = text.split()[1:]
        await admin_panel(update, context)
        return
    elif text.startswith('胁褘写邪褌褜'):
        context.args = text.split()[1:]
        await give_money_admin(update, context)
        return
    elif text.startswith('蟹邪斜褉邪褌褜'):
        context.args = text.split()[1:]
        await take_money_admin(update, context)
        return
    elif text.startswith('斜邪薪'):
        context.args = text.split()[1:]
        await ban_user(update, context)
        return
    elif text.startswith('褉邪蟹斜邪薪'):
        context.args = text.split()[1:]
        await unban_user(update, context)
        return
    elif text.startswith('锌褉芯屑芯泻芯写'):
        context.args = text.split()[1:]
        await create_promocode(update, context)
        return
    elif text.startswith('褉械泻谢邪屑邪'):
        context.args = text.split()[1:]
        await advertisement_command(update, context)
        return
    elif text == '褍斜褉邪褌褜褉械泻谢邪屑褍':
        await remove_ad_command(update, context)
        return
    elif text.startswith('泻褍褉褋'):
        context.args = text.split()[1:]
        await kurs_command(update, context)
        return
    elif text in ['褋褌邪褌懈褋褌懈泻邪', 'stats']:
        await stats_command(update, context)
        return
    
    # 啸械谢锌械褉 泻芯屑邪薪写褘
    elif text.startswith('褏械谢锌械褉'):
        await helper_command(update, context)
        return
    
    # ============ 3. 袝小袥袠 袧袠效袝袚袨 袧袝 小袪袗袘袨孝袗袥袨 ============
   
    
def main():
    """袟邪锌褍褋泻 斜芯褌邪"""
    application = Application.builder().token(BOT_TOKEN).build()
    
    # ============ 袣袨袦袗袧袛蝎 ============
    application.add_handler(CommandHandler("start", start))
    application.add_handler(CommandHandler("help", help_command))
    application.add_handler(CommandHandler("game", game_command))
    application.add_handler(CommandHandler("profile", profile))
    application.add_handler(CommandHandler("balance", balance))
    application.add_handler(CommandHandler("bonus", bonus))
    application.add_handler(CommandHandler("top", top))
    application.add_handler(CommandHandler("transfer", give_money))
    application.add_handler(CommandHandler("stats", stats_command))
    application.add_handler(CommandHandler("promo", promo_command))
    application.add_handler(CommandHandler("earn", earn_command))
    application.add_handler(CommandHandler("exchange", exchange_command))
    application.add_handler(CommandHandler("rate", kurs_command))
    application.add_handler(CommandHandler("advertisement", advertisement_command))
    application.add_handler(CommandHandler("removead", remove_ad_command))
    application.add_handler(CommandHandler("business", business_command))
    application.add_handler(CommandHandler("buybusiness", buy_business_command))
    application.add_handler(CommandHandler("managebusiness", business_management_command))
    application.add_handler(CommandHandler("bank", bank_command))
    application.add_handler(CommandHandler("credit", credit_command))
    application.add_handler(MessageHandler(filters.TEXT & ~filters.COMMAND, handle_text))
    
    # ============ 袠袚袪蝎 ============
    application.add_handler(CommandHandler("mines", mines_game))
    application.add_handler(CommandHandler("football", football_game))
    application.add_handler(CommandHandler("basketball", basketball_game))
    application.add_handler(CommandHandler("darts", darts_game))
    application.add_handler(CommandHandler("roulette", roulette_game))
    application.add_handler(CommandHandler("twentyone", twentyone_game))
    application.add_handler(CommandHandler("cubes", cubes_game))
    application.add_handler(CommandHandler("hilo", hilo_game))
    application.add_handler(CommandHandler("allin", allin_game))
    application.add_handler(CommandHandler("gold", gold_game))
    application.add_handler(CommandHandler("tower", tower_game))
    application.add_handler(CommandHandler("chest", chest_game))
    application.add_handler(CommandHandler("crash", crash_game))
    
    # ============ 袗袛袦袠袧 袣袨袦袗袧袛蝎 ============
    application.add_handler(CommandHandler("admin", admin_panel))
  
    application.add_handler(CommandHandler("givemoney", give_money_admin))
    application.add_handler(CommandHandler("takemoney", take_money_admin))
 
    # ============ 啸袝袥袩袝袪 袣袨袦袗袧袛蝎 ============
    # 袛芯斜邪胁褜褌械 褝褌懈 芯斜褉邪斜芯褌褔懈泻懈
 # 袙 褎褍薪泻褑懈懈 main() 写芯斜邪胁褜褌械:

  

    application.add_handler(CallbackQueryHandler(daily_bonus_callback, pattern="^daily_bonus$"))
    application.add_handler(CallbackQueryHandler(daily_cell_callback, pattern="^daily_cell_"))
    
    application.add_handler(CommandHandler("helper", helper_command))

    application.add_handler(CommandHandler("helper1", helper1_command))
    application.add_handler(CommandHandler("helper2", helper2_command))
    application.add_handler(CommandHandler("helper3", helper3_command))
    application.add_handler(CommandHandler("removehelper", remove_helper_command))
    application.add_handler(CommandHandler("give_bitkoin", give_bitcoin_command))
    # ============ CALLBACK 袨袘袪袗袘袨孝效袠袣袠 ============
 # 1. 小薪邪褔邪谢邪 芯斜褉邪斜芯褌褔懈泻 邪泻褌懈胁邪褑懈懈 褔械泻邪 (褋邪屑褘泄 褋锌械褑懈褎懈褔薪褘泄)
    application.add_handler(CallbackQueryHandler(handle_check_activation, pattern="^check_activate_"))

# 2. 袟邪褌械屑 芯斜褉邪斜芯褌褔懈泻 锌芯写褌胁械褉卸写械薪懈褟 褍写邪谢械薪懈褟 (褌邪泻卸械 褋锌械褑懈褎懈褔薪褘泄)
    application.add_handler(CallbackQueryHandler(check_callback, pattern="^check_delete_confirm_"))

# 3. 袨褋薪芯胁薪芯泄 芯斜褉邪斜芯褌褔懈泻 写谢褟 胁褋械褏 芯褋褌邪谢褜薪褘褏 callback 褔械泻芯胁
    application.add_handler(CallbackQueryHandler(check_callback, pattern="^check_"))

# 4. 袣芯屑邪薪写邪 /check
    application.add_handler(CommandHandler("check", check_command))

    application.add_handler(CallbackQueryHandler(helper_callback, pattern="^helper_"))
    
    application.add_handler(CallbackQueryHandler(help_callback, pattern="^help_"))
    application.add_handler(CallbackQueryHandler(balance_callback, pattern="^balance_"))
    application.add_handler(CallbackQueryHandler(refresh_top_callback, pattern="^refresh_top$"))
    application.add_handler(CallbackQueryHandler(earn_callback, pattern="^earn_"))
    application.add_handler(CallbackQueryHandler(check_sub_callback, pattern="^check_sub_"))
    application.add_handler(CallbackQueryHandler(exchange_callback, pattern="^exchange_"))
    application.add_handler(CallbackQueryHandler(remove_ad_callback, pattern="^removead_"))
    application.add_handler(CallbackQueryHandler(biz_management_callback, pattern="^biz_"))
    application.add_handler(CallbackQueryHandler(bank_callback, pattern="^bank_"))
    application.add_handler(CallbackQueryHandler(deposit_callback, pattern="^deposit_"))
    application.add_handler(CallbackQueryHandler(credit_callback, pattern="^credit_"))
    application.add_handler(CommandHandler("cancel", cancel_command))
    # ============ 袠袚袪袨袙蝎袝 CALLBACK ============
    application.add_handler(CallbackQueryHandler(mines_callback, pattern="^mines_"))
    application.add_handler(CallbackQueryHandler(mines_finished_callback, pattern="^mines_finished$"))
    application.add_handler(CallbackQueryHandler(football_callback, pattern="^fb_"))
    application.add_handler(CallbackQueryHandler(basketball_callback, pattern="^bb_"))
    application.add_handler(CallbackQueryHandler(darts_callback, pattern="^dart_"))
    application.add_handler(CallbackQueryHandler(tower_callback, pattern="^tower_"))

    application.add_handler(CallbackQueryHandler(gold_callback, pattern="^gold_"))
    application.add_handler(CallbackQueryHandler(chest_callback, pattern="^chest_"))
    application.add_handler(CallbackQueryHandler(cubes_callback, pattern="^cubes_"))
    application.add_handler(CallbackQueryHandler(hilo_callback, pattern="^hilo_"))
    application.add_handler(CallbackQueryHandler(twentyone_callback, pattern="^twentyone_"))
    application.add_handler(CallbackQueryHandler(game_callback, pattern="^game_"))
    application.add_handler(CommandHandler("almaz", pyramid_game))
    application.add_handler(CallbackQueryHandler(pyramid_callback, pattern="^pyramid_"))
    application.add_handler(CallbackQueryHandler(give_callback, pattern="^transfer_"))
    # ============ 袗袛袦袠袧 CALLBACK ============
    application.add_handler(CallbackQueryHandler(admin_callback_handler, pattern="^admin_"))
    
    # ============ 啸袝袥袩袝袪 CALLBACK ============
 
    # ============ 袨袘袪袗袘袨孝效袠袣袠 孝袝袣小孝袗 ============
    # 袚谢邪胁薪褘泄 芯斜褉邪斜芯褌褔懈泻 褌械泻褋褌邪 (写芯谢卸械薪 斜褘褌褜 袩袝袪袙蝎袦!)
    application.add_handler(MessageHandler(filters.TEXT & ~filters.COMMAND, handle_text))
    
    # 袛芯锌芯谢薪懈褌械谢褜薪褘械 芯斜褉邪斜芯褌褔懈泻懈 褌械泻褋褌邪
   
    print("鉁� 袙褋械 芯斜褉邪斜芯褌褔懈泻懈 写芯斜邪胁谢械薪褘")
    print("馃 袟邪锌褍褋泻 斜芯褌邪...")
    print(f"馃攼 孝芯泻械薪: {BOT_TOKEN[:10]}...")
    application.run_polling(allowed_updates=Update.ALL_TYPES, drop_pending_updates=True)

# ============ START PROGRAM ============
if __name__ == '__main__':
    main()