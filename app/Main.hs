{-# LANGUAGE OverloadedStrings #-}

module Main (main) where

import Control.Monad.Combinators.Expr
import Data.Text (Text)
import qualified Data.Text as T
import Data.Void
import Text.Megaparsec
import Text.Megaparsec.Char
import qualified Text.Megaparsec.Char.Lexer as L

main :: IO ()
main = do
  print "Enter expression..."
  expr <- getLine
  case parseExpr (T.pack expr) of
        Left err -> print $ "Parse error: " <> show err
        Right ast -> print $ "Result: " <> show (eval ast)

type Parser = Parsec Void Text

sc :: Parser ()
sc = L.space space1 empty empty

lexeme :: Parser a -> Parser a
lexeme = L.lexeme sc

symbol :: Text -> Parser Text
symbol = L.symbol sc

parens :: Parser a -> Parser a
parens = between (symbol "(") (symbol ")")

ident :: Parser Text
ident = lexeme $ T.pack <$> some letterChar

data Expr
  = Lit Value
  | Add Expr Expr
  | Sub Expr Expr
  | Mul Expr Expr
  | Div Expr Expr
  | Neg Expr
  deriving (Show, Eq)

data Value
  = ValNum Float
  | ValStr String
  deriving (Show, Eq)

num :: Parser Float
num = lexeme L.decimal

str :: Parser String
str = lexeme $ char '"' *> many (noneOf ['"']) <* char '"'

atom :: Parser Expr
atom = parens expr
    <|> (Lit . ValNum <$> num)
    <|> (Lit . ValStr <$> str)

ops :: [[Operator Parser Expr]]
ops =
  [
    [ prefix "-" Neg ],
    [ binary "*" Mul,
      binary "/" Div
    ],
    [ binary "+" Add,
      binary "-" Sub
    ]
  ]

binary :: Text -> (Expr -> Expr -> Expr) -> Operator Parser Expr
binary name f = InfixL (f <$ symbol name)

prefix :: Text -> (Expr -> Expr) -> Operator Parser Expr
prefix name f = Prefix (f <$ symbol name)

expr :: Parser Expr
expr = makeExprParser atom ops

parseExpr :: Text -> Either (ParseErrorBundle Text Void) Expr
parseExpr = parse (sc *> expr <* eof) ""

eval :: Expr -> Value
eval (Lit n) = n
eval (Add a b) = opAdd (eval a) (eval b)
eval (Sub a b) = opSub (eval a) (eval b)
eval (Mul a b) = opMul (eval a) (eval b)
eval (Div a b) = opDiv (eval a) (eval b)
eval (Neg a) = opNeg (eval a)

opAdd :: Value -> Value -> Value
opAdd (ValNum a) (ValNum b) = ValNum (a + b)
opAdd (ValStr a) (ValStr b) = ValStr (a ++ b)

opSub :: Value -> Value -> Value
opSub (ValNum a) (ValNum b) = ValNum (a - b)

opMul :: Value -> Value -> Value
opMul (ValNum a) (ValNum b) = ValNum (a * b)

opDiv :: Value -> Value -> Value
opDiv (ValNum a) (ValNum b) = ValNum (a / b)

opNeg :: Value -> Value
opNeg (ValNum x) = ValNum (-x)
