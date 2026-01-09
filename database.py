import os
import json
import datetime
import random
import time

class Database:
    def __init__(self, filename="db/users.json"):
        self.filename = filename
        self.data = {}
        self.promocodes = {}
        self.advertisements = {}
        self.ban_requests = {}
        self.helper_logs = {}
        self.checks = {}  # Система чеков
        self.check_books = {}  # Чековые книжки
        self.settings = {
            "bitcoin_rate": 500,
            "bitcoin_rate_percentage": 0,
            "helper_settings": {}
        }
        self.load()
    
    def load(self):
        """Загрузить все данные из файла"""
        if os.path.exists(self.filename):
            try:
                with open(self.filename, 'r', encoding='utf-8') as f:
                    data = json.load(f)
                    self.data = data.get('users', {})
                    self.promocodes = data.get('promocodes', {})
                    self.advertisements = data.get('advertisements', {})
                    self.ban_requests = data.get('ban_requests', {})
                    self.helper_logs = data.get('helper_logs', {})
                    self.checks = data.get('checks', {})
                    self.check_books = data.get('check_books', {})
                    self.settings = data.get('settings', self.settings)
                    
                    # Загрузка списка администраторов
                    global ADMIN_IDS
                    ADMIN_IDS = []
                    for user_id, user_data in self.data.items():
                        if user_data.get('is_admin', False):
                            ADMIN_IDS.append(int(user_id))
            except Exception as e:
                print(f"Ошибка загрузки БД: {e}")
                self.initialize_default_data()
        else:
            self.initialize_default_data()
    
    def initialize_default_data(self):
        """Инициализация всех данных по умолчанию"""
        self.data = {}
        self.promocodes = {}
        self.advertisements = {}
        self.ban_requests = {}
        self.helper_logs = {}
        self.checks = {}
        self.check_books = {}
        self.settings = {
            "bitcoin_rate": 500,
            "bitcoin_rate_percentage": 0,
            "helper_settings": {}
        }
        
        # Создаем директорию если не существует
        os.makedirs(os.path.dirname(self.filename), exist_ok=True)
    
    def save(self):
        """Сохранить все данные в файл"""
        data = {
            'users': self.data,
            'promocodes': self.promocodes,
            'advertisements': self.advertisements,
            'ban_requests': self.ban_requests,
            'helper_logs': self.helper_logs,
            'checks': self.checks,
            'check_books': self.check_books,
            'settings': self.settings
        }
        try:
            with open(self.filename, 'w', encoding='utf-8') as f:
                json.dump(data, f, ensure_ascii=False, indent=4)
        except Exception as e:
            print(f"Ошибка сохранения БД: {e}")
    
    # ============ ОСНОВНЫЕ МЕТОДЫ ПОЛЬЗОВАТЕЛЕЙ ============
    
    def get_user(self, user_id):
        """Получить данные пользователя или создать нового"""
        user_id_str = str(user_id)
        if user_id_str not in self.data:
            self.data[user_id_str] = {
                "balance": 5000,
                "bitcoin_balance": 0,
                "games_played": 0,
                "wins": 0,
                "losses": 0,
                "won_amount": 0,
                "lost_amount": 0,
                "registration_date": datetime.datetime.now().strftime("%d-%m-%Y %H:%M"),
                "last_bonus": None,
                "status": "Игрок",
                "username": "",
                "banned": False,
                "ban_reason": "",
                "ban_until": "",
                "active_game": None,
                "is_admin": False,
                "helper_rank": 0,
                "business": None,
                "business_balance": 0,
                "business_last_updated": None,
                "completed_advertisements": [],
                "deposits": [],
                "credits": [],
                "reserved_balance": 0  # Для системы чеков
            }
            self.save()
        return self.data[user_id_str]
    
    def update_user(self, user_id, data):
        """Обновить данные пользователя"""
        user = self.get_user(user_id)
        user.update(data)
        self.save()
    
    # ============ СИСТЕМА ЧЕКОВ ============
    
    def has_checkbook(self, user_id):
        """Проверка наличия чековой книжки"""
        user_str = str(user_id)
        return user_str in self.check_books and self.check_books[user_str].get('is_active', False)
    
    def buy_checkbook(self, user_id):
        """Покупка чековой книжки"""
        user_data = self.get_user(user_id)
        user_str = str(user_id)
        
        if user_data['balance'] < CHECKBOOK_PRICE:
            return False, "❌ Недостаточно средств для покупки чековой книжки"
        
        # Списываем средства
        user_data['balance'] -= CHECKBOOK_PRICE
        
        # Создаем или обновляем чековую книжку
        if user_str not in self.check_books:
            self.check_books[user_str] = {
                'purchase_date': datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
                'total_checks_created': 0,
                'total_amount_issued': 0,
                'is_active': True
            }
        else:
            self.check_books[user_str]['is_active'] = True
        
        self.save()
        return True, f"✅ Чековая книжка куплена за {format_number(CHECKBOOK_PRICE)} VsCoin"
    
    def create_check(self, user_id, amount, activations):
        """Создание нового чека"""
        user_str = str(user_id)
        user_data = self.get_user(user_id)
        
        # Проверяем наличие чековой книжки
        if not self.has_checkbook(user_id):
            return None, "❌ У вас нет чековой книжки. Купите её через /check"
        
        # Проверяем минимальную и максимальную сумму
        if amount < MIN_CHECK_AMOUNT:
            return None, f"❌ Минимальная сумма чека: {MIN_CHECK_AMOUNT} VsCoin"
        if amount > MAX_CHECK_AMOUNT:
            return None, f"❌ Максимальная сумма чека: {MAX_CHECK_AMOUNT} VsCoin"
        
        # Проверяем количество активаций
        if activations < 1:
            return None, f"❌ Минимум 1 активация"
        
        # Проверяем общую сумму (максимум 1,000,000)
        total_amount = amount * activations
        if total_amount > 1000000:
            return None, f"❌ Максимальная общая сумма чека не может превышать 1,000,000 VsCoin"
        
        # Проверяем баланс
        if user_data['balance'] < total_amount:
            return None, f"❌ Недостаточно средств. Нужно: {total_amount} VsCoin"
        
        # Генерируем ID и номер чека
        check_id = f"CHK{int(datetime.datetime.now().timestamp())}{random.randint(1000, 9999)}"
        check_number = f"CHK{len(self.checks) + 1}"
        
        # Создаем чек
        self.checks[check_id] = {
            'id': check_id,
            'check_number': check_number,
            'creator_id': user_id,
            'creator_name': user_data.get('username', f'ID:{user_id}'),
            'amount': amount,
            'total_activations': activations,
            'used_activations': 0,
            'total_amount': total_amount,
            'activated_by': [],
            'activation_dates': [],
            'password': None,
            'description': None,
            'status': 'active',
            'created_date': datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
            'expiry_date': None,
            'refund_amount': 0
        }
        
        # Резервируем средства
        user_data['balance'] -= total_amount
        user_data['reserved_balance'] = user_data.get('reserved_balance', 0) + total_amount
        
        # Обновляем статистику чековой книжки
        if user_str in self.check_books:
            self.check_books[user_str]['total_checks_created'] = self.check_books[user_str].get('total_checks_created', 0) + 1
            self.check_books[user_str]['total_amount_issued'] = self.check_books[user_str].get('total_amount_issued', 0) + total_amount
        
        self.save()
        return check_id, f"✅ Чек #{check_number} создан на сумму {format_number(amount)} × {activations}"
    
    def get_check(self, check_id):
        """Получить информацию о чеке"""
        return self.checks.get(check_id)
    
    def get_check_by_number(self, check_number):
        """Получить чек по номеру"""
        for check_id, check_data in self.checks.items():
            if check_data['check_number'] == check_number:
                return check_data
        return None
    
    def get_user_checks(self, user_id):
        """Получить все чеки пользователя"""
        user_checks = []
        for check_id, check_data in self.checks.items():
            if check_data['creator_id'] == user_id and check_data['status'] == 'active':
                user_checks.append((check_id, check_data))
        
        # Сортируем по дате создания (новые сначала)
        user_checks.sort(key=lambda x: x[1]['created_date'], reverse=True)
        return user_checks
    
    def set_check_password(self, check_id, password):
        """Установить пароль для чека"""
        if check_id in self.checks:
            self.checks[check_id]['password'] = password
            self.save()
            return True
        return False
    
    def set_check_description(self, check_id, description):
        """Установить описание для чека"""
        if check_id in self.checks:
            self.checks[check_id]['description'] = description
            self.save()
            return True
        return False
    
    def activate_check(self, check_id, user_id, password=None):
        """Активация чека (теперь можно активировать свой собственный чек)"""
        if check_id not in self.checks:
            return False, "❌ Чек не найден"
        
        check_data = self.checks[check_id]
        
        # Проверяем статус
        if check_data['status'] != 'active':
            return False, "❌ Этот чек уже не активен"
        
        # Проверяем количество активаций
        if check_data['used_activations'] >= check_data['total_activations']:
            check_data['status'] = 'completed'
            self.save()
            return False, "❌ Все активации этого чека уже использованы"
        
        # Проверяем пароль
        if check_data['password'] and check_data['password'] != password:
            return False, "❌ Неверный пароль"
        
        # Проверяем, не активировал ли уже пользователь
        if user_id in check_data['activated_by']:
            return False, "❌ Вы уже активировали этот чек"
        
        # Начисляем средства пользователю
        user_data = self.get_user(user_id)
        user_data['balance'] += check_data['amount']
        
        # Обновляем данные чека
        check_data['used_activations'] += 1
        check_data['activated_by'].append(user_id)
        check_data['activation_dates'].append(datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S"))
        
        # Если активаций больше нет, помечаем как завершенный
        if check_data['used_activations'] >= check_data['total_activations']:
            check_data['status'] = 'completed'
        
        # Освобождаем зарезервированные средства у создателя
        creator_data = self.get_user(check_data['creator_id'])
        reserved_balance = creator_data.get('reserved_balance', 0)
        creator_data['reserved_balance'] = max(0, reserved_balance - check_data['amount'])
        
        # Обновляем баланс создателя (возвращаем неиспользованную часть)
        if check_data['status'] == 'completed':
            remaining_balance = creator_data['reserved_balance']
            creator_data['balance'] += remaining_balance
            creator_data['reserved_balance'] = 0
            check_data['refund_amount'] = remaining_balance
        
        self.save()
        
        return True, f"✅ Чек активирован! Получено {format_number(check_data['amount'])} VsCoin"
    
    def delete_check(self, check_id, user_id):
        """Удаление чека"""
        if check_id not in self.checks:
            return False, "❌ Чек не найден"
        
        check_data = self.checks[check_id]
        
        # Проверяем права
        if check_data['creator_id'] != user_id:
            return False, "❌ Вы не являетесь создателем этого чека"
        
        # Вычисляем сумму к возврату
        remaining_activations = check_data['total_activations'] - check_data['used_activations']
        refund_amount = remaining_activations * check_data['amount']
        
        # Возвращаем средства создателю
        user_data = self.get_user(user_id)
        user_data['balance'] += refund_amount
        
        # Уменьшаем зарезервированный баланс
        reserved_balance = user_data.get('reserved_balance', 0)
        user_data['reserved_balance'] = max(0, reserved_balance - refund_amount)
        
        # Помечаем чек как отмененный
        check_data['status'] = 'cancelled'
        check_data['refund_amount'] = refund_amount
        
        self.save()
        return True, f"✅ Чек удален. Возвращено {format_number(refund_amount)} VsCoin"
    
    # ============ ОСТАЛЬНЫЕ МЕТОДЫ ============
    
    def get_top_users(self, limit=10):
        """Получить топ пользователей по балансу"""
        users = [(uid, data) for uid, data in self.data.items() 
                if not data.get("banned", False) and not data.get("is_admin", False)]
        sorted_users = sorted(users, key=lambda x: x[1]["balance"], reverse=True)
        return sorted_users[:limit]
    
    def add_promocode(self, code, amount, uses=1):
        """Добавить промокод"""
        self.promocodes[code] = {
            'amount': amount, 
            'uses': uses, 
            'used_by': [],
            'created_at': datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
            'created_by': None
        }
        self.save()
    
    def use_promocode(self, code, user_id):
        """Использовать промокод"""
        if code in self.promocodes:
            promocode = self.promocodes[code]
            if user_id not in promocode['used_by'] and len(promocode['used_by']) < promocode['uses']:
                promocode['used_by'].append(user_id)
                self.save()
                return promocode['amount']
        return 0
    
    def add_advertisement(self, task_id, channel, bitcoin_reward):
        """Добавить рекламное задание"""
        self.advertisements[task_id] = {
            'channel': channel,
            'bitcoin_reward': bitcoin_reward
        }
        self.save()
    
    def remove_advertisement(self, task_id):
        """Удалить рекламное задание"""
        if task_id in self.advertisements:
            del self.advertisements[task_id]
            self.save()
            return True
        return False
    
    def get_all_promocodes(self):
        """Получить все промокоды"""
        return self.promocodes
    
    def get_all_advertisements(self):
        """Получить все рекламные задания"""
        return self.advertisements
    
    def get_active_games(self):
        """Получить активные игры"""
        active_games = []
        for user_id, user_data in self.data.items():
            if user_data.get('active_game'):
                active_games.append({
                    'user_id': user_id,
                    'username': user_data.get('username', 'Unknown'),
                    'game': user_data['active_game']
                })
        return active_games
    
    # Хелпер система
    def set_helper_rank(self, user_id, rank):
        """Установить ранг помощника"""
        user_data = self.get_user(user_id)
        user_data['helper_rank'] = rank
        if rank > 0:
            user_data['status'] = f"Хелпер {rank}"
        else:
            user_data['status'] = "Игрок"
        self.save()
    
    def log_helper_action(self, helper_id, action_type, details):
        """Записать действие помощника в лог"""
        log_id = str(int(time.time()))
        self.helper_logs[log_id] = {
            'helper_id': helper_id,
            'action_type': action_type,
            'details': details,
            'timestamp': datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")
        }
        self.save()
    
    def create_ban_request(self, requester_id, target_id, days, reason):
        """Создать заявку на бан"""
        request_id = str(int(time.time()))
        requester_data = self.get_user(requester_id)
        target_data = self.get_user(target_id)
        
        self.ban_requests[request_id] = {
            'id': request_id,
            'requester_id': requester_id,
            'requester_name': requester_data.get('username', f'ID:{requester_id}'),
            'target_id': target_id,
            'target_name': target_data.get('username', f'ID:{target_id}'),
            'days': days,
            'reason': reason,
            'status': 'pending',
            'processed_by': None,
            'created_at': datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
            'processed_at': None
        }
        self.save()
        return request_id
    
    def get_pending_ban_requests(self):
        """Получить ожидающие заявки на бан"""
        return [req for req in self.ban_requests.values() if req['status'] == 'pending']
    
    def approve_ban_request(self, request_id, processor_id):
        """Одобрить заявку на бан"""
        if request_id in self.ban_requests:
            request = self.ban_requests[request_id]
            target_id = request['target_id']
            days = request['days']
            reason = request['reason']
            
            # Баним пользователя
            target_data = self.get_user(target_id)
            target_data['banned'] = True
            target_data['ban_reason'] = reason
            ban_until = datetime.datetime.now() + datetime.timedelta(days=days)
            target_data['ban_until'] = ban_until.strftime("%d-%m-%Y %H:%M:%S")
            
            # Обновляем заявку
            request['status'] = 'approved'
            request['processed_by'] = processor_id
            request['processed_at'] = datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")
            
            self.save()
            return True
        return False
    
    def reject_ban_request(self, request_id, processor_id):
        """Отклонить заявку на бан"""
        if request_id in self.ban_requests:
            request = self.ban_requests[request_id]
            request['status'] = 'rejected'
            request['processed_by'] = processor_id
            request['processed_at'] = datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")
            self.save()
            return True
        return False
    
    def get_banned_users(self):
        """Получить забаненных пользователей"""
        return [(uid, data) for uid, data in self.data.items() if data.get('banned', False)]
    
    def unban_user(self, user_id):
        """Разбанить пользователя"""
        user_data = self.get_user(user_id)
        user_data['banned'] = False
        user_data['ban_reason'] = ''
        user_data['ban_until'] = ''
        self.save()
    
    def get_pending_credit_requests(self):
        """Получить ожидающие кредитные заявки"""
        pending = []
        for user_id, user_data in self.data.items():
            for credit in user_data.get('credits', []):
                if credit.get('status') == 'pending':
                    pending.append({
                        'user_id': int(user_id),
                        'user_data': user_data,
                        'credit_data': credit
                    })
        return pending
    
    def approve_credit_request(self, user_id, amount, term, processor_id):
        """Одобрить кредитную заявку"""
        user_data = self.get_user(user_id)
        
        for credit in user_data.get('credits', []):
            if (credit['amount'] == amount and 
                credit['term'] == term and 
                credit['status'] == 'pending'):
                
                credit['status'] = 'approved'
                credit['approval_date'] = datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")
                credit['approved_by'] = processor_id
                user_data['balance'] += amount
                
                self.save()
                return True
        return False
    
    def get_statistics(self):
        """Получить статистику для панели хелперов"""
        total_users = len(self.data)
        total_balance = sum(user.get('balance', 0) for user in self.data.values())
        total_games = sum(user.get('games_played', 0) for user in self.data.values())
        
        helpers = sum(1 for user in self.data.values() if user.get('helper_rank', 0) > 0)
        banned = sum(1 for user in self.data.values() if user.get('banned', False))
        pending_bans = len(self.get_pending_ban_requests())
        pending_credits = len(self.get_pending_credit_requests())
        
        return {
            'total_users': total_users,
            'total_balance': total_balance,
            'total_games': total_games,
            'helpers': helpers,
            'banned': banned,
            'pending_bans': pending_bans,
            'pending_credits': pending_credits
        }
    
    def cleanup_old_ban_requests(self, days_old=30):
        """Очистить старые заявки на бан"""
        now = datetime.datetime.now()
        to_delete = []
        
        for request_id, request in self.ban_requests.items():
            if request['status'] in ['approved', 'rejected']:
                try:
                    processed_at = datetime.datetime.strptime(request['processed_at'], "%Y-%m-%d %H:%M:%S")
                    if (now - processed_at).days > days_old:
                        to_delete.append(request_id)
                except:
                    pass
        
        for request_id in to_delete:
            del self.ban_requests[request_id]
        
        if to_delete:
            self.save()
        
        return len(to_delete)
    
    def cleanup_old_helper_logs(self, days_old=90):
        """Очистить старые логи помощников"""
        now = datetime.datetime.now()
        to_delete = []
        
        for log_id, log in self.helper_logs.items():
            try:
                timestamp = datetime.datetime.strptime(log['timestamp'], "%Y-%m-%d %H:%M:%S")
                if (now - timestamp).days > days_old:
                    to_delete.append(log_id)
            except:
                pass
        
        for log_id in to_delete:
            del self.helper_logs[log_id]
        
        if to_delete:
            self.save()
        
        return len(to_delete)
    
    def get_user_by_username(self, username):
        """Найти пользователя по username"""
        for user_id, user_data in self.data.items():
            if user_data.get('username', '').lower() == username.lower():
                return int(user_id), user_data
        return None, None
    
    def get_helper_logs(self, helper_id=None, limit=50):
        """Получить логи помощников"""
        logs = list(self.helper_logs.values())
        
        if helper_id:
            logs = [log for log in logs if log['helper_id'] == helper_id]
        
        # Сортировка по времени (новые сначала)
        logs.sort(key=lambda x: x['timestamp'], reverse=True)
        
        return logs[:limit]
    
    def get_user_statistics(self, user_id):
        """Получить статистику пользователя"""
        user_data = self.get_user(user_id)
        
        return {
            'balance': user_data.get('balance', 0),
            'games_played': user_data.get('games_played', 0),
            'wins': user_data.get('wins', 0),
            'losses': user_data.get('losses', 0),
            'won_amount': user_data.get('won_amount', 0),
            'lost_amount': user_data.get('lost_amount', 0),
            'bitcoin_balance': user_data.get('bitcoin_balance', 0),
            'banned': user_data.get('banned', False),
            'helper_rank': user_data.get('helper_rank', 0),
            'is_admin': user_data.get('is_admin', False),
            'registration_date': user_data.get('registration_date', 'Unknown'),
            'business': user_data.get('business'),
            'deposits_count': len(user_data.get('deposits', [])),
            'credits_count': len(user_data.get('credits', []))
        }
    
    def backup_database(self, backup_dir="backups"):
        """Создать резервную копию базы данных"""
        try:
            os.makedirs(backup_dir, exist_ok=True)
            timestamp = datetime.datetime.now().strftime("%Y%m%d_%H%M%S")
            backup_file = os.path.join(backup_dir, f"backup_{timestamp}.json")
            
            data = {
                'users': self.data,
                'promocodes': self.promocodes,
                'advertisements': self.advertisements,
                'ban_requests': self.ban_requests,
                'helper_logs': self.helper_logs,
                'checks': self.checks,
                'check_books': self.check_books,
                'settings': self.settings,
                'backup_date': timestamp
            }
            
            with open(backup_file, 'w', encoding='utf-8') as f:
                json.dump(data, f, ensure_ascii=False, indent=4)
            
            return backup_file
        except Exception as e:
            print(f"Ошибка создания бэкапа: {e}")
            return None

# Создаем глобальный экземпляр базы данных
db = Database()