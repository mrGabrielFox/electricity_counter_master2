import os
import glob

def export_dart_files():
    output_file = "all_dart_code.txt"
    
    with open(output_file, 'w', encoding='utf-8') as outfile:
        # Сначала pubspec.yaml
        if os.path.exists('pubspec.yaml'):
            outfile.write("=== pubspec.yaml ===\n")
            with open('pubspec.yaml', 'r', encoding='utf-8') as pubspec:
                outfile.write(pubspec.read())
            outfile.write("\n\n")
        
        # Затем все Dart файлы из lib
        dart_files = glob.glob('lib/**/*.dart', recursive=True)
        
        for dart_file in sorted(dart_files):
            outfile.write(f"=== {dart_file} ===\n")
            with open(dart_file, 'r', encoding='utf-8') as infile:
                outfile.write(infile.read())
            outfile.write("\n\n")
    
    print(f"Все файлы экспортированы в {output_file}")

if __name__ == "__main__":
    export_dart_files()
    
    # Этот код выгружает всесь проект в один файл.
    # Запуск из корневой папки проекта!!!
    # Команда для запуска:
    #
    # python export_code.py