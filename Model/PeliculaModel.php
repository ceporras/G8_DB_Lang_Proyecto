<?php

include_once $_SERVER['DOCUMENT_ROOT'] . '/G8_DB_Lang_Proyecto/Model/DbModel.php';

function getFuncionesByPelicula($ID_Pelicula)
{
    try {
        $conn = OpenDB();
        $sql = "CALL sp_getFuncionesByPelicula('$ID_Pelicula')";
        $result = mysqli_query($conn, $sql);
        CloseDB($conn);
        return $result;
    } catch (Exception $e) {
        return false;
    }
}

function getPelicula($ID_Pelicula)
{
    $conn = null;
    $stid = null;
    $cursor = null;

    try {

        $conn = OpenDB();
        $sql = "BEGIN :cursor := FN_GET_PELICULA_ID(:ID_Pelicula); END;";
        $stid = oci_parse($conn, $sql);
        $cursor = oci_new_cursor($conn);
        oci_bind_by_name($stid, ':cursor', $cursor, -1, OCI_B_CURSOR);
        oci_bind_by_name($stid, ':ID_Pelicula', $ID_Pelicula);

        if (!oci_execute($stid)) {
            $e = oci_error($stid);
            throw new Exception($e['message']);
        }

        if (!oci_execute($cursor)) {
            $e = oci_error($cursor);
            throw new Exception($e['message']);
        }

        $datos = oci_fetch_array($cursor, OCI_ASSOC + OCI_RETURN_NULLS);

        return $datos ?: null;

    } catch (Exception $e) {
        return false;
    } finally {
        if ($cursor) {
            oci_free_statement($cursor);
        }
        CloseDB($conn, $stid);
    }
}



/* CRUD GÉNEROS */

function ConsultarGenerosModel()
{
    $conn = OpenDB();

    try {
        $stmt = $conn->prepare("CALL spGetGeneros()");
        $stmt->execute();

        $resultado = $stmt->get_result();
        $generos = [];

        while ($fila = $resultado->fetch_assoc()) {
            $generos[] = $fila;
        }

        $resultado->free();
        $stmt->close();

        return $generos;
    } catch (Exception $e) {
        return false;
    } finally {
        CloseDB($conn);
    }
}



function ConsultarGeneroPorIdModel($idGenero)
{
    $conn = OpenDB();

    try {

        $stmt = $conn->prepare("CALL spGetGeneroById(?)");
        $stmt->bind_param("i", $idGenero);
        $stmt->execute();

        $resultado = $stmt->get_result();
        $genero = $resultado->fetch_assoc();

        $resultado->free();
        $stmt->close();

        return $genero;
    } catch (Exception $e) {
        return false;
    } finally {
        CloseDB($conn);
    }
}

function RegistrarGeneroModel($nombre)
{
    $conn = OpenDB();

    try {

        $stmt = $conn->prepare("CALL spAddGenero(?)");
        $stmt->bind_param("s", $nombre);
        $stmt->execute();
        $stmt->close();

        return true;
    } catch (Exception $e) {
        addLog(timestamp(), "ERROR", "RegistrarGeneroModel", $e);
        return false;
    } finally {
        CloseDB($conn);
    }
}

function ActualizarGeneroModel($idGenero, $nombre)
{
    $conn = OpenDB();

    try {
        $stmt = $conn->prepare("CALL spUpdateGenero(?, ?)");
        $stmt->bind_param("is", $idGenero, $nombre);
        $stmt->execute();
        $stmt->close();

        return true;
    } catch (Exception $e) {
        addLog(timestamp(), "ERROR", "ActualizarGeneroModel", $e);
        return false;
    } finally {
        CloseDB($conn);
    }
}

function EliminarGeneroModel($idGenero)
{
    $conn = OpenDB();

    try {
        $stmt = $conn->prepare("CALL spDeleteGenero(?)");
        $stmt->bind_param("i", $idGenero);
        $stmt->execute();
        $stmt->close();

        return true;
    } catch (Exception $e) {
        addLog(timestamp(), "ERROR", "EliminarGeneroModel", $e);
        return false;
    } finally {
        CloseDB($conn);
    }
}

/* CRUD PÉLICULAS */

function ConsultarPeliculasModel()
{
    $conn = OpenDB();

    try {
        $stmt = $conn->prepare("CALL spGetPeliculas()");
        $stmt->execute();

        $resultado = $stmt->get_result();
        $peliculas = [];

        while ($fila = $resultado->fetch_assoc()) {
            $peliculas[] = $fila;
        }

        $resultado->free();
        $stmt->close();

        return $peliculas;
    } catch (Exception $e) {
        addLog(timestamp(), "ERROR", "ConsultarPeliculasModel", $e);
        return false;
    } finally {
        CloseDB($conn);
    }
}

function ConsultarPeliculaPorIdModel($idPelicula)
{
    $conn = OpenDB();

    try {
        $stmt = $conn->prepare("CALL spGetPeliculaById(?)");
        $stmt->bind_param("i", $idPelicula);
        $stmt->execute();

        $resultadoPelicula = $stmt->get_result();
        $pelicula = $resultadoPelicula->fetch_assoc();
        $resultadoPelicula->free();

        $generos = [];

        if ($stmt->more_results()) {
            $stmt->next_result();

            $resultadoGeneros = $stmt->get_result();

            while ($fila = $resultadoGeneros->fetch_assoc()) {
                $generos[] = $fila;
            }

            $resultadoGeneros->free();
        }

        $stmt->close();

        if (!$pelicula) {
            return null;
        }

        $pelicula['GenerosSeleccionados'] = $generos;

        return $pelicula;
    } catch (Exception $e) {
        addLog(timestamp(), "ERROR", "ConsultarPeliculaPorIdModel", $e);
        return false;
    } finally {
        CloseDB($conn);
    }
}

function RegistrarPeliculaModel(
    $titulo,
    $sinopsis,
    $duracion,
    $clasificacion,
    $fechaEstreno,
    $urlTrailer,
    $urlPoster,
    $idioma,
    $generos
) {
    $conn = OpenDB();

    try {
        $conn->begin_transaction();

        // Registrar las  películas

        $stmt = $conn->prepare(
            "CALL spAddPelicula(?, ?, ?, ?, ?, ?, ?, ?)"
        );

        $stmt->bind_param(
            "ssisssss",
            $titulo,
            $sinopsis,
            $duracion,
            $clasificacion,
            $fechaEstreno,
            $urlTrailer,
            $urlPoster,
            $idioma
        );

        $stmt->execute();

        $resultado = $stmt->get_result();
        $fila = $resultado->fetch_assoc();

        if (!$fila || !isset($fila['ID_Pelicula'])) {
            throw new Exception(
                'No se pudo obtener el ID de la película registrada.'
            );
        }

        $idPelicula = (int) $fila['ID_Pelicula'];

        $resultado->free();
        $stmt->close();

        LimpiarResultadosPendientes($conn);


        if (!empty($generos) && is_array($generos)) {

            foreach ($generos as $idGenero) {
                $idGenero = (int) $idGenero;

                $stmtGenero = $conn->prepare(
                    "CALL spAddGeneroToPelicula(?, ?)"
                );

                $stmtGenero->bind_param(
                    "ii",
                    $idPelicula,
                    $idGenero
                );

                $stmtGenero->execute();
                $stmtGenero->close();

                LimpiarResultadosPendientes($conn);
            }
        }

        $conn->commit();

        return $idPelicula;
    } catch (Exception $e) {
        addLog(timestamp(), "ERROR", "RegistrarPeliculaModel", $e);
        return false;
    } finally {
        CloseDB($conn);
    }
}

function ActualizarPeliculaModel(
    $idPelicula,
    $titulo,
    $sinopsis,
    $duracion,
    $clasificacion,
    $fechaEstreno,
    $urlTrailer,
    $urlPoster,
    $estado,
    $idioma
) {
    $conn = OpenDB();

    try {

        $stmt = $conn->prepare(
            "CALL spUpdatePelicula(?, ?, ?, ?, ?, ?, ?, ?, ?, ?)"

        );

        $stmt->bind_param(
            "ississssis",
            $idPelicula,
            $titulo,
            $sinopsis,
            $duracion,
            $clasificacion,
            $fechaEstreno,
            $urlTrailer,
            $urlPoster,
            $estado,
            $idioma
        );

        $stmt->execute();
        $stmt->close();

        return true;
    } catch (Exception $e) {
        addLog(timestamp(), "ERROR", "ActualizarPeliculaModel", $e);
        return false;
    } finally {
        CloseDB($conn);
    }
}


function CambiarEstadoPeliculaModel($idPelicula, $estado)
{
    $conn = OpenDB();

    try {
        $stmt = $conn->prepare(
            "CALL spChangeEstadoPelicula(?, ?)"
        );

        $stmt->bind_param(
            "ii",
            $idPelicula,
            $estado
        );

        $stmt->execute();
        $stmt->close();

        return true;
    } catch (Exception $e) {
        addLog(timestamp(), "ERROR", "CambiarEstadoPeliculaModel", $e);
        return false;
    } finally {
        CloseDB($conn);
    }
}

function EliminarPeliculaModel($idPelicula)
{
    $conn = OpenDB();

    try {
        $stmt = $conn->prepare("CALL spDeletePelicula(?)");
        $stmt->bind_param("i", $idPelicula);
        $stmt->execute();
        $stmt->close();

        return true;
    } catch (Exception $e) {
        addLog(timestamp(), "ERROR", "EliminarPeliculaModel", $e);
        return false;
    } finally {
        CloseDB($conn);
    }
}

function LimpiarResultadosPendientes($conn)
{
    while ($conn->more_results()) {
        $conn->next_result();

        if ($resultado = $conn->store_result()) {
            $resultado->free();
        }
    }
}

function ConsultarPeliculasInicioModel()
{
    $conn = OpenDB();
    $peliculas = [];

    try {
        $stmt = $conn->prepare(
            "CALL spGetPeliculasInicio()"
        );

        $stmt->execute();
        $resultado = $stmt->get_result();

        while ($fila = $resultado->fetch_assoc()) {
            $peliculas[] = $fila;
        }

        $resultado->free();
        $stmt->close();

        while ($conn->more_results()) {
            $conn->next_result();

            if ($resultadoPendiente = $conn->store_result()) {
                $resultadoPendiente->free();
            }
        }

        return $peliculas;

    } catch (Exception $e) {
        addLog(
            timestamp(),
            "ERROR",
            "ConsultarPeliculasInicioModel",
            $e
        );

        return false;

    } finally {
        CloseDB($conn);
    }
}

//FN_GETALL_PELICULA_GENERO
function ConsultarPeliculasPorGeneroModel($idGenero)
{
    $peliculas = [];

    try {
        $conn = OpenDB();
        $sql = "BEGIN :cursor := FN_GETALL_PELICULA_GENERO(:idGenero); END;";
        $stid = oci_parse($conn, $sql);
        $cursor = oci_new_cursor($conn);

        oci_bind_by_name($stid, ':cursor', $cursor, -1, OCI_B_CURSOR);
        oci_bind_by_name($stid, ':idGenero', $idGenero);


        if (!oci_execute($stid)) {
            $e = oci_error($stid);
            throw new Exception($e['message']);
        }

        if (!oci_execute($cursor)) {
            $e = oci_error($cursor);
            throw new Exception($e['message']);
        }
        
        while (($row = oci_fetch_array($cursor, OCI_ASSOC + OCI_RETURN_NULLS)) !== false) {
            $peliculas[] = $row;
        }

        

        //LimpiarResultadosPendientes($conn);
        //DEBUG
        /*echo '<pre>';
        var_dump($peliculas);
        echo '</pre>';
        die();*/

        return !empty($peliculas) ? $peliculas : null;


    } catch (Exception $e) {
        return false;

    } finally {
        if ($cursor) {
            oci_free_statement($cursor);
        }
        CloseDB($conn, $stid);
    }
}
