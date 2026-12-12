import type { Metadata } from "next";
import { Inter, JetBrains_Mono } from "next/font/google";
import { AudioLines, LogOut } from "lucide-react";
import Link from "next/link";
import "./globals.css";
import { Button } from "@/components/ui/button";
import { NavLink } from "@/components/klarify/nav-link";
import { query } from "@/lib/db";
import { currentUser, type Role } from "@/lib/session";
import { signOut } from "./actions";

const inter = Inter({ variable: "--font-inter", subsets: ["latin"] });
const mono = JetBrains_Mono({ variable: "--font-jetbrains-mono", subsets: ["latin"] });

export const metadata: Metadata = {
  title: "Klarify",
  description: "Kinyarwanda TTS transcript review and verification",
};

const LINKS: Record<Role, [string, string][]> = {
  CONTRIBUTOR: [["/correct", "Correct"]],
  REVIEWER: [["/review", "Review"]],
  ADMIN: [["/admin", "Flags"], ["/security", "Security"]],
};

type ConnInfo = { PDB: string; DB_USER: string; DEMO_DATE: string | null };

export default async function RootLayout({ children }: LayoutProps<"/">) {
  const user = await currentUser();
  const [info] = await query<ConnInfo>(
    `SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb, SYS_CONTEXT('USERENV', 'SESSION_USER') AS db_user,
            TO_CHAR(demo_date, 'fmDay DD-Mon-YYYY', 'NLS_DATE_LANGUAGE=ENGLISH') AS demo_date
     FROM   vw_demo_clock`
  );
  const links = user ? [...LINKS[user.ROLE], ["/dashboard", "Dashboard"], ["/search", "Search"]] : [];

  return (
    <html lang="en" className={`${inter.variable} ${mono.variable} h-full antialiased`}>
      <body className="flex min-h-full flex-col bg-background">
        <header className="border-b bg-background">
          <div className="mx-auto flex h-14 max-w-6xl items-center gap-6 px-4">
            <Link href="/" className="flex items-center gap-2 font-semibold tracking-tight">
              <AudioLines className="size-5" /> Klarify
            </Link>
            <nav className="flex gap-1">
              {links.map(([href, label]) => (
                <NavLink key={href} href={href}>{label}</NavLink>
              ))}
            </nav>
            {user && (
              <form action={signOut} className="ml-auto flex items-center gap-3 text-sm">
                <span className="text-muted-foreground">
                  {user.USERNAME} · {user.ROLE.toLowerCase()}
                </span>
                <Button variant="ghost" size="sm" type="submit">
                  <LogOut /> Sign out
                </Button>
              </form>
            )}
          </div>
        </header>
        {info?.DEMO_DATE && (
          <div className="bg-foreground py-2 text-center text-sm text-background">
            Demo date set by the owner: the rule treats today as <b>{info.DEMO_DATE}</b>.
          </div>
        )}
        <main className="mx-auto w-full max-w-6xl flex-1 px-4 py-6">{children}</main>
        <footer className="border-t bg-background py-3 text-center text-xs text-muted-foreground">
          Connected to PDB <b className="font-mono">{info?.PDB}</b> as <b className="font-mono">{info?.DB_USER}</b> ·
          Oracle 21c XE · business rules enforced in PL/SQL
        </footer>
      </body>
    </html>
  );
}
