#Завдання 1. Читання файлів

import json
from pathlib import Path

INCOMING = Path("incoming")


def to_int(value):
    if isinstance(value, bool):
        raise ValueError("bool замість числа")
    if isinstance(value, int):
        return value
    number = float(str(value).strip().replace(",", "."))
    if not number.is_integer():
        raise ValueError(f"дрібне значення {value!r}")
    return int(number)


def to_float(value):
    if isinstance(value, bool):
        raise ValueError("bool замість числа")
    return float(str(value).strip().replace(",", "."))


def to_str(value):
    if value is None:
        raise ValueError("порожнє значення")
    return str(value).strip()


def to_float_or_str(value):
    try:
        return to_float(value)
    except (ValueError, TypeError):
        return to_str(value)


SCHEMA = {
    "order_id": to_int,
    "customer_id": to_int,
    "country_code": to_str,
    "created_at": to_str,
    "status": to_str,
    "product_id": to_int,
    "quantity": to_int,
    "unit_price": to_float,
    "total_amount": to_float_or_str,
}


def clean_order(raw):
    order = {}
    for field, convert in SCHEMA.items():
        if field not in raw:
            raise ValueError(f"нема поля {field}")
        try:
            order[field] = convert(raw[field])
        except (ValueError, TypeError) as e:
            raise ValueError(f"поле {field}: {e}")
    return order


def process_order(order):
    print(order)


def process_file(path):
    ok = bad = 0
    with open(path, encoding="utf-8") as f:
        for line_no, line in enumerate(f, start=1):
            line = line.strip()
            if not line:
                continue
            try:
                order = clean_order(json.loads(line))
            except json.JSONDecodeError:
                print(f"{path.name}, строка {line_no}: некоректний JSON")
                bad += 1
                continue
            except ValueError as e:
                print(f"{path.name}, строка {line_no}: {e}")
                bad += 1
                continue
            process_order(order)
            ok += 1
    return ok, bad


def main():
    files = sorted(INCOMING.glob("orders_*.jsonl")) 
    if not files:
        print("Нових файлів немає")
        return
    for path in files:
        ok, bad = process_file(path)
        print(f"{path.name}: оброблено {ok}, пропущено {bad}")


if __name__ == "__main__":
    main()


#Завдання 2. Підсумок дня

import json
import math
from pathlib import Path

INCOMING = Path("incoming")


def parse_amount(value):
    if value is None:
        return None
    if isinstance(value, bool):
        raise ValueError("bool замість числа")
    if isinstance(value, (int, float)):
        number = float(value)
    elif isinstance(value, str):
        text = value.strip().replace(" ", "").replace(",", ".")
        if not text:
            return None  
        number = float(text)
    else:
        raise ValueError(f"тип не підходить {type(value).__name__}")
    if not math.isfinite(number):
        raise ValueError("nan або inf")
    return number


def summarize_file(path):
    date = path.stem[len("orders_"):]  
    orders_cnt = 0
    total_amount = 0.0
    no_amount = 0
    bad = 0

    with open(path, encoding="utf-8") as f:
        for line_no, line in enumerate(f, start=1):
            line = line.strip()
            if not line:
                continue
            try:
                order = json.loads(line)
                amount = parse_amount(order.get("total_amount"))
            except (json.JSONDecodeError, AttributeError, ValueError) as e:
                print(f"{path.name}, рядок{line_no}: пропускаю ({e})")
                bad += 1
                continue
            if amount is None:
                no_amount += 1
                continue
            orders_cnt += 1
            total_amount += amount

    return {
        "date": date,
        "orders_cnt": orders_cnt,
        "total_amount": round(total_amount, 2),
        "no_amount": no_amount,
        "bad": bad,
    }


def main():
    files = sorted(INCOMING.glob("orders_*.jsonl"))  
    if not files:
        print("Нових файлыв нема")
        return

    results = [summarize_file(path) for path in files]

    print(f"{'date':<12}{'orders_cnt':>12}{'total_amount':>18}")
    for r in results:
        print(f"{r['date']:<12}{r['orders_cnt']:>12}{r['total_amount']:>18,.2f}")

    for r in results:
        if r["no_amount"] or r["bad"]:
            print(f"{r['date']}: без суми {r['no_amount']}, битих рядків {r['bad']}")


if __name__ == "__main__":
    main()

#Завдання 3. Звіт

import json
import math
from pathlib import Path

INCOMING = Path("incoming")
OUTPUT_DIR = Path("output")
REPORT = OUTPUT_DIR / "daily_report.json"


def parse_amount(value):
    if value is None:
        return None
    if isinstance(value, bool):
        raise ValueError("bool замість числа")
    if isinstance(value, (int, float)):
        number = float(value)
    elif isinstance(value, str):
        text = value.strip().replace(" ", "").replace(",", ".")
        if not text:
            return None
        number = float(text)
    else:
        raise ValueError(f"тип не підходить {type(value).__name__}")
    if not math.isfinite(number):
        raise ValueError("nan або inf")
    return number


def summarize_file(path):
    date = path.stem[len("orders_"):] 
    orders_cnt = 0
    total_amount = 0.0

    with open(path, encoding="utf-8") as f:
        for line_no, line in enumerate(f, start=1):
            line = line.strip()
            if not line:
                continue
            try:
                order = json.loads(line)
                amount = parse_amount(order.get("total_amount"))
            except (json.JSONDecodeError, AttributeError, ValueError) as e:
                print(f"{path.name}, рядок {line_no}: пропускаю ({e})")
                continue
            if amount is None:
                continue
            orders_cnt += 1
            total_amount += amount

    return date, {"orders_cnt": orders_cnt, "total_amount": round(total_amount, 2)}


def load_report():
    if not REPORT.exists():
        return {}
    with open(REPORT, encoding="utf-8") as f:
        return json.load(f)


def save_report(report):
    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    tmp = REPORT.with_suffix(".json.tmp")
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(report, f, ensure_ascii=False, indent=2, sort_keys=True)
    tmp.replace(REPORT)  


def main():
    files = sorted(INCOMING.glob("orders_*.jsonl"))  
    if not files:
        print("Нових файлів нема")
        return
    report = load_report()

    for path in files:
        date, summary = summarize_file(path)
        report[date] = summary 
        print(f"{date}: orders_cnt={summary['orders_cnt']}, total_amount={summary['total_amount']}")

    save_report(report)
    print(f"Звіт записан: {REPORT} (днів у звіті): {len(report)})")


if __name__ == "__main__":
    main()


#Завдання 4. Перенесення оброблених файлів

import json
import math
import re
from pathlib import Path

INCOMING = Path("incoming")
PROCESSED = Path("processed")
OUTPUT_DIR = Path("output")
REPORT = OUTPUT_DIR / "daily_report.json"

NAME_RE = re.compile(r"^orders_(\d{4}-\d{2}-\d{2})\.jsonl$")


def parse_amount(value):
    if value is None:
        return None
    if isinstance(value, bool):
        raise ValueError("bool замість числа")
    if isinstance(value, (int, float)):
        number = float(value)
    elif isinstance(value, str):
        text = value.strip().replace(" ", "").replace(",", ".")
        if not text:
            return None
        number = float(text)
    else:
        raise ValueError(f"непідходить тип {type(value).__name__}")
    if not math.isfinite(number):
        raise ValueError("nan або inf")
    return number


def find_files():
    files = []
    for path in sorted(INCOMING.glob("*.jsonl")):
        if NAME_RE.match(path.name):
            files.append(path)
        else:
            print(f"Пропускаю файл з неочікуванним ім'ям: {path.name}")
    return files


def summarize_file(path):
    date = NAME_RE.match(path.name).group(1)
    orders_cnt = 0
    total_amount = 0.0

    with open(path, encoding="utf-8") as f:
        for line_no, line in enumerate(f, start=1):
            line = line.strip()
            if not line:
                continue
            try:
                order = json.loads(line)
                amount = parse_amount(order.get("total_amount"))
            except (json.JSONDecodeError, AttributeError, ValueError) as e:
                print(f"{path.name}, рядок {line_no}: пропускаю ({e})")
                continue
            if amount is None:
                continue
            orders_cnt += 1
            total_amount += amount

    return date, {"orders_cnt": orders_cnt, "total_amount": round(total_amount, 2)}


def load_report():
    if not REPORT.exists():
        return {}
    with open(REPORT, encoding="utf-8") as f:
        return json.load(f)


def save_report(report):
    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    tmp = REPORT.with_suffix(".json.tmp")
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(report, f, ensure_ascii=False, indent=2, sort_keys=True)
    tmp.replace(REPORT)


def move_to_processed(files):
    PROCESSED.mkdir(parents=True, exist_ok=True)
    for path in files:
        path.replace(PROCESSED / path.name)


def main():
    files = find_files()
    if not files:
        print("Нових файлів нема")
        return  

    report = load_report()

    for path in files:
        date, summary = summarize_file(path)
        report[date] = summary
        print(f"{date}: orders_cnt={summary['orders_cnt']}, total_amount={summary['total_amount']}")

    save_report(report)          
    move_to_processed(files)     
    print(f"Звіт записан: {REPORT} (днів у звіті: {len(report)})")


if __name__ == "__main__":
    main()