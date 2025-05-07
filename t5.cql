COMBINE P.csv INNER JOIN Q.csv ON $1 == $5 | EXTRACT COLUMNS
    $1,
    IF $2 == "" THEN $6 ELSE $2,
    IF $3 == "" THEN $7 ELSE $3,
    IF $4 == "" THEN $8 ELSE $4 | SORT BY $2 DESC | SORT BY $1 DESC