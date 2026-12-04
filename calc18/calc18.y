%{
/* Code based on Niemann: "Lex & Yacc" */
#include <stdio.h>
#include <stdlib.h>
#include <stdarg.h>
#include <string.h>
#include "calc18.h"

extern int yylineno;
int yylex(void);

void yyerror(char*);

static NODE *require_lvalue(NODE *p) {
   if (p->t != ID && !(p->t == OPR &&
       (p->x == UNARY + '*' || p->x == '[')))
      yyerror("modifiable lvalue required");
   return p;
}

static void emit_definitions(NODE *p);

/*
 * History
 * =======
 * 201202AP initial revision
 * 201203AP resolved yacc conflicts
 *          labels, goto lbl, logical AND/OR/NOT
 * 201204AP function call, return
 * 210102AP -Lnum to start label defs
 *
 */

#define HILO(x)   (65535 & (x))

// NB. leaks CONFOLDx leak memory
#define CONFOLD1(op,cop,a) \
   (a && CON == a->t)? con(HILO(cop (a->x))) : opr(op,a,NULL)

#define CONFOLD2(op,a,cop,b) \
   (a && b && CON == a->t && CON == b->t) \
   ? con(HILO(HILO(a->x) cop HILO(b->x))) \
   : opr(op,a,b)

#define LOGFOLD1(op,cop,a) \
   (a && CON == a->t)? con(cop (a->x)? 0xFFFF : 0) : opr(op,a,NULL)

#define LOGFOLD2(op,a,cop,b) \
   (a && b && CON == a->t && CON == b->t) \
   ? con((a->x) cop (b->x)? 0xFFFF : 0) \
   : opr(op,a,b)

%}

%union {
   int con;
   char sym;
   char *str;
   NODE *ptr;
};

%token <con> CONST
%token <sym> VAR DOTS
%token <str> STRING
%token WHILE IF FOR INC DEC GOTO RETURN EXTRN AUTO REGISTER FUNCALL PREINC PREDEC POSTINC POSTDEC ILST XLST FUNDEF VARDEF VECDEF EXTDEF AUTODEF REGDEF SWITCH CASE INIVPTR
%nonassoc IFX
%nonassoc ELSE

%right '=' AOR AAND AEQ ANE ALT ALE AGT AGE ASHL ASHR AADD ASUB AMOD AMUL ADIV
%left '?' ':'
%left LOR
%left LAND
%left '|'
%left '^'
%left '&'
%left GE LE EQ NE '>' '<'
%left SHR SHL
%left '+' '-'
%left '*' '/' '%'

%type <ptr> stmt compound_stmt stmt_list expr expr_list id id_list simplestmt unary postfix primary extdef definition

%%

program:
          definition            { emit_definitions($1); exit(Err); }
        ;

definition:
          definition extdef     { $$ = opr(INT, $1, $2); }
        | /* NULL */            { $$ = NULL; }
        ;


extdef:
          VAR id_list ';'          { markdata($1); $$ = opr(VARDEF, id($1), opr(INT,con(2),$2)); }
        | VAR '[' CONST ']' id_list ';' { markdata($1); $$ = opr(VECDEF, id($1), opr(INT,con(2*$3),$5)); }
        | VAR '(' id_list ')' stmt { $$ = opr(FUNDEF, id($1), opr(INT, $3, $5)); }
        ;

id_list:
          /* NULL */            { $$ = NULL; }
        | id                    { $$ = opr(ILST, NULL, $1); }
        | id_list ',' id        { $$ = opr(ILST, $1, $3); }
        ;

id:
          VAR                   { $$ = id($1); }
        | VAR CONST             { $$ = id($1); $$->a[0] = con(2*$2); }
        | CONST                 { $$ = con($1); $$->a[0] = con($1); }
        | STRING                { $$ = str($1); }
        | DOTS                  { $$ = id(0); }
        ;

simplestmt:                     { $$ = opr(';', NULL, NULL); }
        | expr                  { $$ = $1; }
        ;

stmt:
          ';'                   { $$ = opr(';', NULL, NULL); }
        | EXTRN id_list ';'     { $$ = opr(EXTDEF, $2, NULL); }
        | AUTO id_list ';'      { $$ = opr(AUTODEF, $2, NULL); }
        | REGISTER id_list ';'  { $$ = opr(REGDEF, $2, NULL); }
        | expr ';'              { $$ = $1; }
        | WHILE '(' expr ')' stmt
                                { $$ = opr(WHILE, $3, $5); }
        | compound_stmt         { $$ = $1; }
        | SWITCH expr compound_stmt { $$ = opr(SWITCH,$2,$3); }
        | CASE expr ':'         { $$ = opr(CASE, $2, NULL); }
        /*  1   2    3    4          5   6    7 */
        | FOR '(' stmt stmt simplestmt ')' stmt
                                { $$ = opr(FOR, $7, opr(INT, $3, opr(INT, $4, $5))); }
        | IF '(' expr ')' stmt %prec IFX
                                { $$ = opr3(IF, $3, $5, NULL); }
        | IF '(' expr ')' stmt ELSE stmt
                                { $$ = opr3(IF, $3, $5, $7); }
        | VAR ':' stmt          { $$ = opr(':', id($1), $3); }
        | GOTO VAR ';'          { $$ = opr(GOTO, id($2), NULL); }
        | RETURN ';'            { $$ = opr(RETURN, NULL, NULL); }
        | RETURN '(' expr ')' ';' { $$ = opr(RETURN, $3, NULL); }
        | error ';'             { $$ = NULL; }
        | error '}'             { $$ = NULL; }
        ;

compound_stmt:
        '{' stmt_list '}'       { $$ = $2; }
        ;

stmt_list:
          stmt                  { $$ = $1; }
        | stmt_list stmt        { $$ = opr(';', $1, $2); }
        ;

expr_list:
          /* NULL */            { $$ = NULL; }
        | expr                  { $$ = opr(XLST, NULL, $1); }
        | expr_list ',' expr    { $$ = opr(XLST, $1, $3); }
        ;

expr:
          unary                 { $$ = $1; }
        | expr '=' expr       { $$ = opr('=', require_lvalue($1), $3); }
        | expr AOR expr       { $$ = opr(AOR, require_lvalue($1), $3); }
        | expr AAND expr       { $$ = opr(AAND, require_lvalue($1), $3); }
        | expr AEQ expr       { $$ = opr(AEQ, require_lvalue($1), $3); }
        | expr ANE expr       { $$ = opr(ANE, require_lvalue($1), $3); }
        | expr ALT expr       { $$ = opr(ALT, require_lvalue($1), $3); }
        | expr ALE expr       { $$ = opr(ALE, require_lvalue($1), $3); }
        | expr AGT expr       { $$ = opr(AGT, require_lvalue($1), $3); }
        | expr AGE expr       { $$ = opr(AGE, require_lvalue($1), $3); }
        | expr ASHL expr       { $$ = opr(ASHL, require_lvalue($1), $3); }
        | expr ASHR expr       { $$ = opr(ASHR, require_lvalue($1), $3); }
        | expr AADD expr       { $$ = opr(AADD, require_lvalue($1), $3); }
        | expr ASUB expr       { $$ = opr(ASUB, require_lvalue($1), $3); }
        | expr AMOD expr       { $$ = opr(AMOD, require_lvalue($1), $3); }
        | expr AMUL expr       { $$ = opr(AMUL, require_lvalue($1), $3); }
        | expr ADIV expr       { $$ = opr(ADIV, require_lvalue($1), $3); }
        | expr '+' expr         { $$ = CONFOLD2('+',$1,+,$3); }
        | expr '-' expr         { $$ = CONFOLD2('-',$1,-,$3); }
        | expr '*' expr         { $$ = CONFOLD2('*',$1,*,$3); }
        | expr '/' expr         { $$ = CONFOLD2('/',$1,/,$3); }
        | expr '%' expr         { $$ = CONFOLD2('%',$1,%,$3); }
        | expr SHR expr         { $$ = CONFOLD2(SHR,$1,>>,$3); }
        | expr SHL expr         { $$ = CONFOLD2(SHL,$1,<<,$3); }
        | expr '<' expr         { $$ = LOGFOLD2('<',$1,<,$3); }
        | expr '>' expr         { $$ = LOGFOLD2('>',$1,>,$3); }
        | expr GE expr          { $$ = LOGFOLD2(GE, $1,>=,$3); }
        | expr LE expr          { $$ = LOGFOLD2(LE, $1,<=,$3); }
        | expr NE expr          { $$ = LOGFOLD2(NE, $1,!=,$3); }
        | expr EQ expr          { $$ = LOGFOLD2(EQ, $1,==,$3); }
        | expr '&' expr         { $$ = CONFOLD2('&',$1,&,$3); }
        | expr '^' expr         { $$ = CONFOLD2('^',$1,^,$3); }
        | expr '|' expr         { $$ = CONFOLD2('|',$1,|,$3); }
        | expr LAND expr        { $$ = opr(LAND, $1, $3); }
        | expr LOR expr         { $$ = opr(LOR, $1, $3); }
        | expr '?' expr ':' expr
                                { $$ = opr('?', $1, opr(INT, $3, $5)); }
        ;

/* The postfix operators bind tighter than any prefix operator.  Keep
 * lvalue validation separate from precedence: a grouped lvalue is still
 * an lvalue, but an increment or arithmetic result is not. */
unary:
          postfix               { $$ = $1; }
        | INC unary             { $$ = opr(PREINC, require_lvalue($2), NULL); }
        | DEC unary             { $$ = opr(PREDEC, require_lvalue($2), NULL); }
        | '*' unary             { $$ = opr(UNARY + '*', $2, NULL); }
        | '&' unary             { $$ = opr(UNARY + '&', require_lvalue($2), NULL); }
        | '-' unary             { $$ = CONFOLD1(UNARY + '-',-,$2); }
        | '!' unary             { $$ = LOGFOLD1('!',!,$2); }
        | '~' unary             { $$ = CONFOLD1('~',~,$2); }
        ;

postfix:
          primary               { $$ = $1; }
        | postfix '[' expr ']'  { $$ = opr('[', $1, $3); }
        | postfix '(' expr_list ')' {
             NODE *callee = $1;
             if (callee->t != ID || (callee->attr & A_PAREN))
                callee = opr(INT, callee, NULL);
             $$ = opr(FUNCALL, callee, $3);
          }
        | postfix INC           { $$ = opr(POSTINC, require_lvalue($1), NULL); }
        | postfix DEC           { $$ = opr(POSTDEC, require_lvalue($1), NULL); }
        ;

primary:
          VAR                   { $$ = id($1); }
        | CONST                 { $$ = con($1); }
        | STRING                { $$ = str($1); }
        | '(' expr ')'          { $$ = $2; $$->attr |= A_PAREN; }
        ;

%%
/* Collect external data names before emitting function bodies so forward
 * references to pointer variables can be distinguished from direct calls. */
static void prepare_labels(NODE *p) {
   if (!p || (p->t != OPR && p->t != INT))
      return;
   if (p->t == OPR && (p->x == ':' || p->x == GOTO))
      defcls(p->a[0]->x, C_LABEL, 0);
   prepare_labels(p->a[0]);
   prepare_labels(p->a[1]);
}

static void emit_definitions(NODE *p) {
   if (!p)
      return;
   emit_definitions(p->a[0]);
   if (!Err) {
      NODE *def = p->a[1];
      if (def->x == FUNDEF)
         prepare_labels(def->a[1]->a[1]);
      ex(def);
   }
   freenod(p->a[1]);
   free(p);
}

NODE *nod(int typ, int x, char *s, NODE *a0,NODE *a1) {
   NODE *ret;

   ret = malloc(sizeof(NODE));
   ret->t = typ;
   ret->x = x;
   ret->s = s;
   ret->a[0] = a0;
   ret->a[1] = a1;
   ret->attr = 0;
   ret->r    = NULL;
   return ret;
}

void freenod(NODE *p) {
   int i, n;
   char *s;

   if (!p) return;
   if (OPR == p->t || INT == p->t)
      for (i = 0; i < 2; i++)
         if (p->a[i])
            freenod(p->a[i]);
   if (p->s) {
      s = p->s;
      H(" ..STR%d=%s\n",p->x,s);
      H(" ORG*+(* AND 1)\n");
      H("L%d: CONST #",p->x);
      n = strlen(s);
      for (i = 0; i < n; i++)
         H("%02X",s[i]);
      H("13"); // DC3
      H("\n");
      free(s);
   }
   free(p);
}

void yyerror(char *s) {
   fprintf(stderr, "%d: %s\n", yylineno, s);
   Err = 1;
}

void usage(void) {
   fprintf(stderr,"beb18 [-d] [-h] [-v]\n\n");
   fprintf(stderr,"B compiler for CDP1802. input = stdin, output = stdout\n\n");
   fprintf(stderr,"options:\n");
   fprintf(stderr,"  -d       compiler dbg info\n");
   fprintf(stderr,"  -h       help\n");
   fprintf(stderr,"  -Lnum    start labels at num\n");
   fprintf(stderr,"  -O[s|t]  'optimize' for space or time\n");
   fprintf(stderr,"  -v       variable access stats\n");
   fprintf(stderr,"  -V       verbose\n");
   exit(1);
}

int main(int argc, char*argv[]) {
   int i;

   opt = OTIME;
   defsym("...");
   for (i = 1; i < argc; i++) {
      if ('-' == *argv[i])
         switch (argv[i][1]) {
         case 'd': dbg = 1; break;
         case 'O': if ('s' == argv[i][2]) opt = OSPACE;
                   break;
         case 'h': usage();
         case 'r': regpar = 1; break;
         case 'v': varstat = 1; break;
         case 'L': lbl = atoi(argv[i]+2); break;
         case 'V': verbose = 1; break;
         }
   }
   H(" ..LBL=%d\n",lbl);
   yyparse();
   exit(Err);
}

/* vim: set ts=3 sw=3 et: */
