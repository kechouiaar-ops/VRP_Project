"""Relance une méthode (toutes ses graines) :  python rerun.py tabou [instance]"""
import csv
import sys
import main

if __name__ == "__main__":
    algo, only = sys.argv[1], sys.argv[2:]
    rows = list(csv.DictReader(open(main.RESULTS / "resultats.csv", encoding="utf-8")))
    instances = main.load_instances()
    for k, r in enumerate(rows):
        if r["algorithme"] == algo and (not only or r["instance"] in only):
            rows[k] = main.run_one(instances[r["instance"]], algo, int(r["graine"] or 0),
                                   float(r["limite_s"]))
            print(r["instance"], r["graine"], rows[k]["statut"], rows[k]["distance"], flush=True)
            main.write(main.RESULTS / "resultats.csv", rows)
    main.summary()
