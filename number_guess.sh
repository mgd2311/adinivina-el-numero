#!/bin/bash
# number_guess.sh - full version with PostgreSQL persistence

# Ajusta este comando si tu usuario/DB difieren
PSQL="psql -X --username=freecodecamp --dbname=number_guess -t --no-align -c"

echo -n "Enter your username: "
read USERNAME

# Limitar username a 22 chars (especificado por el ejercicio)
USERNAME="${USERNAME:0:22}"

# Escapar apóstrofes para SQL
ESC_USERNAME="${USERNAME//\'/\'\'}"

# Buscar usuario en la BD
USER_INFO=$($PSQL "SELECT games_played, best_game FROM users WHERE username='$ESC_USERNAME';")

if [[ -z $USER_INFO ]]; then
  # Usuario nuevo
  echo "Welcome, $USERNAME! It looks like this is your first time here."
  $PSQL "INSERT INTO users(username, games_played, best_game) VALUES ('$ESC_USERNAME', 0, NULL);" >/dev/null
else
  IFS="|" read -r GAMES_PLAYED BEST_GAME <<< "$USER_INFO"
  echo "Welcome back, $USERNAME! You have played $GAMES_PLAYED games, and your best game took $BEST_GAME guesses."
fi

# Generar número secreto
SECRET=$(( RANDOM % 1000 + 1 ))
GUESS_COUNT=0

echo -n "Guess the secret number between 1 and 1000: "
while read GUESS; do
  if ! [[ $GUESS =~ ^[0-9]+$ ]]; then
    echo -n "That is not an integer, guess again: "
    continue
  fi

  ((GUESS_COUNT++))
  if (( GUESS > SECRET )); then
    echo -n "It's lower than that, guess again: "
  elif (( GUESS < SECRET )); then
    echo -n "It's higher than that, guess again: "
  else
    echo "You guessed it in $GUESS_COUNT tries. The secret number was $SECRET. Nice job!"

    # Actualizar estadísticas en la BD
    CUR=$($PSQL "SELECT games_played, best_game FROM users WHERE username='$ESC_USERNAME';")
    IFS="|" read -r CUR_GAMES CUR_BEST <<< "$CUR"

    # Si CUR_GAMES vacío, inicializar
    if [[ -z $CUR_GAMES ]]; then
      CUR_GAMES=0
      CUR_BEST=NULL
    fi

    NEW_GAMES=$((CUR_GAMES + 1))

    if [[ $CUR_BEST == "NULL" || -z $CUR_BEST ]]; then
      $PSQL "UPDATE users SET games_played=$NEW_GAMES, best_game=$GUESS_COUNT WHERE username='$ESC_USERNAME';" >/dev/null
    else
      if (( GUESS_COUNT < CUR_BEST )); then
        $PSQL "UPDATE users SET games_played=$NEW_GAMES, best_game=$GUESS_COUNT WHERE username='$ESC_USERNAME';" >/dev/null
      else
        $PSQL "UPDATE users SET games_played=$NEW_GAMES WHERE username='$ESC_USERNAME';" >/dev/null
      fi
    fi

    break
  fi
done