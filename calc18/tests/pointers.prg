/* Every failed check returns an identifiable nonzero result. */
add1(x) { return (x+1); }
invoke(f,x) { return (f(x)); }
main() {
   extrn add1, fp;
   auto p, v 3, x, f;
   p = v;
   *p = 10;
   *p++ = 11;
   *p = 20;
   if (v[0] != 11) return (1);
   x = (*p)++;
   if (x != 20 || *p != 21) return (2);
   x = ++*p;
   if (x != 22 || *p != 22) return (3);
   x = (*p)--;
   if (x != 22 || *p != 21) return (4);
   x = --*p;
   if (x != 20 || *p != 20) return (5);
   x = *--p;
   if (x != 11 || p != v) return (6);
   x = *p++;
   if (x != 11 || p != v+1) return (7);
   x = ++v[0];
   if (x != 12) return (8);
   x = v[0]--;
   if (x != 12 || v[0] != 11) return (9);
   *p =+ 2;
   if (*p != 22) return (10);
   x = (*p) = 23;
   if (x != 23 || *p != 23) return (11);
   f = &add1;
   if (f(2) != 3) return (12);
   if (fp(3) != 4) return (13);
   v[0] = f;
   if (v[0](4) != 5) return (14);
   if ((f)(5) != 6) return (15);
   if (invoke(f,6) != 7) return (16);
   return (0);
}
fp add1;
