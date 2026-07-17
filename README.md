# electricity_counter_master2

A new Flutter project.

[//1//] 
Основные команды для деплоя
1. Сборка Flutter Web

flutter build web --release


2. Деплой на Firebase Hosting

firebase deploy --only hosting


3. Или одной командой (сборка + деплой)

flutter build web --release && firebase deploy --only hosting

[//2//] 
Полезные команды для просмотра статуса
1. Проверить текущий проект Firebase

firebase projects:list


2. Посмотреть историю деплоев

firebase hosting:channel:list


3. Открыть deployed сайт

firebase open hosting



[//3//] 
Для Git репозитория

1. Закоммитить изменения

git add .
git commit -m "your commit message"
git push



2. Если нужно обновить зависимости

flutter pub get



3. Быстрая команда "на каждый день"


flutter build web --release && firebase deploy --only hosting && git add . && git commit -m "deploy updates" && git push


Всё уже настроено, так что этих команд достаточно! 🚀

flutter build web --release; firebase deploy