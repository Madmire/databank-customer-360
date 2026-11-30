from pathlib import Path
import duckdb
import pandas as pd

xlsx = next(p for p in Path("data/raw").glob("*.xlsx") if not p.name.startswith("~$"))
print(f"Lecture de : {xlsx.name}")

con = duckdb.connect("data/databank.duckdb")
con.execute("create schema if not exists raw")

# 1. feuilles du fichier fourni
for name, df in pd.read_excel(xlsx, sheet_name=None).items():
    if name == "README":
        continue
    con.register("df", df)
    con.execute(f"create or replace table raw.{name.lower()} as select * from df")
    print(f"{name}: {len(df)} lignes")

# 2. données synthétiques ajoutées : une table par CSV
for csv in sorted(Path("data/synthetic").glob("*.csv")):
    date_columns = [c for c in pd.read_csv(csv, nrows=0).columns if "date" in c]
    df = pd.read_csv(csv, parse_dates=date_columns)
    con.register("df", df)
    con.execute(f"create or replace table raw.{csv.stem} as select * from df")
    print(f"{csv.stem} (synthétique): {len(df)} lignes")

con.close()