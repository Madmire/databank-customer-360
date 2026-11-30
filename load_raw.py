from pathlib import Path
import duckdb
import pandas as pd

# Le premier fichier Excel trouvé dans data/raw (on ignore les fichiers temporaires d'Excel)
xlsx = next(p for p in Path("data/raw").glob("*.xlsx") if not p.name.startswith("~$"))
print(f"Lecture de : {xlsx.name}")

con = duckdb.connect("data/databank.duckdb")
con.execute("create schema if not exists raw")

for name, df in pd.read_excel(xlsx, sheet_name=None).items():
    if name == "README":
        continue
    con.register("df", df)
    con.execute(f"create or replace table raw.{name.lower()} as select * from df")
    print(f"{name}: {len(df)} lignes")

con.close()