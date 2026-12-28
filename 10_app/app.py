"""VetCare desktop interface. Run: python app.py"""
import tkinter as tk
from tkinter import ttk, messagebox
from db import run_query
from screens import SCREENS


class VetCare(tk.Tk):
    def __init__(self):
        super().__init__()
        self.title("VetCare | Veterinary Clinic Management")
        self.geometry("1050x690")
        self.minsize(820, 560)
        self.configure(bg="#f1f5f4")
        style = ttk.Style(self)
        style.theme_use("clam")
        style.configure("Treeview", rowheight=28, font=("Segoe UI", 10))
        style.configure("Treeview.Heading", font=("Segoe UI", 10, "bold"))
        style.configure("TButton", padding=7)
        style.configure("TLabel", font=("Segoe UI", 10))
        self.profile = tk.StringVar(value="Receptionist")
        self.screen = tk.StringVar()
        self.search = tk.StringVar()
        self.status = tk.StringVar(value="Not connected yet")
        self.role_status = tk.StringVar(value="Database role: —")
        self.make_layout()
        self.change_profile()

    def make_layout(self):
        header = tk.Frame(self, bg="#164e45", padx=20, pady=14)
        header.pack(fill="x")
        tk.Label(header, text="VetCare", bg="#164e45", fg="white", font=("Segoe UI", 25, "bold")).pack(anchor="w")
        tk.Label(header, text="Veterinary Clinic Management System  |  PostgreSQL demo", bg="#164e45", fg="#d9efe8", font=("Segoe UI", 10)).pack(anchor="w")
        main = ttk.Frame(self, padding=16)
        main.pack(fill="both", expand=True)
        top = ttk.Frame(main)
        top.pack(fill="x", pady=(0, 12))
        ttk.Label(top, text="Demo profile:").pack(side="left", padx=(0, 6))
        profile_box = ttk.Combobox(top, textvariable=self.profile, values=list(SCREENS), state="readonly", width=17)
        profile_box.pack(side="left", padx=(0, 18))
        profile_box.bind("<<ComboboxSelected>>", lambda event: self.change_profile())
        ttk.Label(top, text="Screen:").pack(side="left", padx=(0, 6))
        self.screen_box = ttk.Combobox(top, textvariable=self.screen, state="readonly", width=21)
        self.screen_box.pack(side="left")
        self.screen_box.bind("<<ComboboxSelected>>", lambda event: self.change_screen())
        ttk.Button(top, text="Refresh", command=self.refresh).pack(side="right")
        self.search_bar = ttk.Frame(main)
        ttk.Label(self.search_bar, text="Search owner name:").pack(side="left")
        search_entry = ttk.Entry(self.search_bar, textvariable=self.search, width=35)
        search_entry.pack(side="left", padx=8)
        search_entry.bind("<Return>", lambda event: self.refresh())
        ttk.Button(self.search_bar, text="Search", command=self.refresh).pack(side="left")
        ttk.Button(self.search_bar, text="Clear", command=self.clear_search).pack(side="left", padx=5)
        self.actions = ttk.Frame(main)
        self.actions.pack(side="bottom", fill="x", pady=(12, 0))
        self.table_area = ttk.Frame(main)
        self.table_area.pack(fill="both", expand=True)
        self.table = ttk.Treeview(self.table_area, show="headings", selectmode="browse")
        yscroll = ttk.Scrollbar(self.table_area, orient="vertical", command=self.table.yview)
        xscroll = ttk.Scrollbar(self.table_area, orient="horizontal", command=self.table.xview)
        self.table.configure(yscrollcommand=yscroll.set, xscrollcommand=xscroll.set)
        self.table.grid(row=0, column=0, sticky="nsew")
        yscroll.grid(row=0, column=1, sticky="ns")
        xscroll.grid(row=1, column=0, sticky="ew")
        self.table_area.rowconfigure(0, weight=1)
        self.table_area.columnconfigure(0, weight=1)
        self.table.tag_configure("odd", background="#eaf2ef")
        footer = tk.Frame(self, bg="#e0ebe7", padx=16, pady=8)
        footer.pack(fill="x", side="bottom")
        tk.Label(footer, textvariable=self.role_status, bg="#e0ebe7", fg="#164e45").pack(side="left")
        tk.Label(footer, textvariable=self.status, bg="#e0ebe7", fg="#243b35").pack(side="right")

    def change_profile(self):
        names = list(SCREENS[self.profile.get()])
        self.screen_box.configure(values=names)
        self.screen.set(names[0])
        self.change_screen()

    def current_screen(self):
        return SCREENS[self.profile.get()][self.screen.get()]

    def change_screen(self):
        screen = self.current_screen()
        self.search.set("")
        self.search_bar.pack_forget()
        if "search" in screen:
            self.search_bar.pack(fill="x", pady=(0, 8), before=self.table_area)
        for child in self.actions.winfo_children():
            child.destroy()
        for action in screen.get("actions", []):
            ttk.Button(self.actions, text=action[0], command=lambda a=action: self.open_form(a)).pack(side="left", padx=(0, 8))
        if screen.get("actions"):
            ttk.Label(self.actions, text="Select a row to prefill its ID.").pack(side="right")
        self.table.delete(*self.table.get_children())
        columns = screen["columns"]
        self.table.configure(columns=columns)
        for col in columns:
            self.table.heading(col, text=col)
            width = 90 if "ID" in col else (300 if col in ("Clinical notes", "Reason", "Description") else 155)
            self.table.column(col, width=width, minwidth=70, anchor="w")
        self.refresh()

    def clear_search(self):
        self.search.set("")
        self.refresh()

    def refresh(self):
        screen = self.current_screen()
        self.table.delete(*self.table.get_children())
        self.role_status.set("Database role: —")
        self.status.set("Connecting...")
        self.update_idletasks()
        text = self.search.get().strip()
        statement, params = (screen["search"], (f"%{text}%",)) if text and "search" in screen else (screen["query"], ())
        try:
            role, rows = run_query(self.profile.get(), statement, params)
            for i, row in enumerate(rows):
                self.table.insert("", "end", values=["" if value is None else str(value) for value in row], tags=("odd",) if i % 2 else ())
            self.role_status.set(f"Database role: {role}")
            self.status.set(f"Connected | {len(rows)} rows" + (" (limit 500)" if len(rows) == 500 else ""))
        except Exception as error:
            self.status.set("Query failed")
            messagebox.showerror("Database", str(error), parent=self)

    def open_form(self, action):
        label, statement, fields, id_index = action
        profile = self.profile.get()
        window = tk.Toplevel(self)
        window.title(label)
        window.transient(self)
        window.grab_set()
        form = ttk.Frame(window, padding=20)
        form.pack(fill="both", expand=True)
        variables = []
        for i, (name, converter) in enumerate(fields):
            ttk.Label(form, text=name).grid(row=i, column=0, sticky="w", pady=5, padx=(0, 10))
            value = tk.StringVar()
            variables.append(value)
            if isinstance(converter, tuple):
                widget = ttk.Combobox(form, textvariable=value, values=converter, state="readonly", width=38)
                value.set(converter[0])
            else:
                widget = ttk.Entry(form, textvariable=value, width=42)
            widget.grid(row=i, column=1, sticky="ew", pady=5)
        selected = self.table.selection()
        if selected and id_index is not None:
            variables[id_index].set(self.table.item(selected[0], "values")[0])

        def save():
            try:
                params = []
                for var, (_, converter) in zip(variables, fields):
                    if isinstance(converter, tuple):
                        if var.get() not in converter:
                            raise ValueError("Select a valid option.")
                        params.append(var.get())
                    else:
                        params.append(converter(var.get()))
                params = tuple(params)
                if not messagebox.askyesno("Confirm", "Save this change to PostgreSQL?", parent=window):
                    return
                role, rows = run_query(profile, statement, params)
                if not rows:
                    messagebox.showwarning("No change", "No matching record was found.", parent=window)
                    return
            except Exception as error:
                messagebox.showerror("Not saved", str(error), parent=window)
                return
            window.destroy()
            self.refresh()
            messagebox.showinfo("Saved", f"Transaction committed. Returned ID: {rows[0][0]}", parent=self)

        buttons = ttk.Frame(form)
        buttons.grid(row=len(fields), column=0, columnspan=2, sticky="e", pady=(12, 0))
        ttk.Button(buttons, text="Cancel", command=window.destroy).pack(side="left", padx=5)
        ttk.Button(buttons, text="Save", command=save).pack(side="left")
        form.columnconfigure(1, weight=1)


if __name__ == "__main__":
    VetCare().mainloop()
