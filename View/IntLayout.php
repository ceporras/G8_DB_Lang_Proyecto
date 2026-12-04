<?php

function Navbar()
{
    echo '
    <nav class="navbar navbar-expand-lg navbar-dark fixed-top">
        <div class="container">

            <a
                class="navbar-brand d-flex align-items-center"
                href="/G8_DB_Lang_Proyecto/View/index.php"
            >
                <img
                    src="/G8_DB_Lang_Proyecto/View/images/logo-golden-frame.jpeg"
                    alt="Logo Golden Frame"
                    class="logo"
                >

                <span class="ms-2">
                    Golden Frame Cinemas
                </span>
            </a>

            <button
                class="navbar-toggler"
                type="button"
                data-bs-toggle="collapse"
                data-bs-target="#menuPrincipal"
                aria-controls="menuPrincipal"
                aria-expanded="false"
                aria-label="Mostrar menú"
            >
                <span class="navbar-toggler-icon"></span>
            </button>

            <div
                class="collapse navbar-collapse"
                id="menuPrincipal"
            >
                <ul class="navbar-nav ms-auto align-items-lg-center">

                    <li class="nav-item">
                        <a
                            class="nav-link"
                            href="/G8_DB_Lang_Proyecto/View/index.php#inicio"
                            aria-current="page"
                        >
                            Inicio
                        </a>
                    </li>

                    <li class="nav-item">
                        <a
                            class="nav-link"
                            href="/G8_DB_Lang_Proyecto/View/index.php#cartelera"
                        >
                            Cartelera
                        </a>
                    </li>

                    <li class="nav-item">
                        <a
                            class="nav-link"
                            href="/G8_DB_Lang_Proyecto/View/index.php#promociones"
                        >
                            Promociones
                        </a>
                    </li>

                    <li class="nav-item">
                        <a
                            class="nav-link"
                            href="/G8_DB_Lang_Proyecto/View/index.php#nosotros"
                        >
                            Nosotros
                        </a>
                    </li>

                    <li class="nav-item">
                        <a
                            class="nav-link"
                            href="/G8_DB_Lang_Proyecto/View/index.php#contacto"
                        >
                            Contacto
                        </a>
                    </li>';

                    //mostrar solo logueado
                    if (isset($_SESSION["ID_Cliente"])) {
                        //mostrar solo admin
                        
                        if ($_SESSION["ID_Rol"]==1) {
                    echo '
                    <li class="nav-item dropdown">

                        <a
                            class="nav-link dropdown-toggle"
                            href="javascript:void(0)"
                            id="administracionDropdown"
                            role="button"
                            data-bs-toggle="dropdown"
                            aria-expanded="false"
                        >
                            Administración
                        </a>

                        <ul
                            class="dropdown-menu dropdown-menu-dark"
                            aria-labelledby="administracionDropdown"
                        >
                            <li>
                                <a
                                    class="dropdown-item"
                                    href="/G8_DB_Lang_Proyecto/View/AdmPeliculas.php"
                                >
                                    Películas
                                </a>
                            </li>

                            <li>
                                <a
                                    class="dropdown-item"
                                    href="/G8_DB_Lang_Proyecto/View/AdmGeneros.php"
                                >
                                    Géneros
                                </a>
                            </li>

                            <li>
                                <a
                                    class="dropdown-item"
                                    href="/G8_DB_Lang_Proyecto/View/AdmFunciones.php"
                                >
                                    Funciones
                                </a>
                            </li>
                            <li>
                                <a
                                    class="dropdown-item"
                                    href="/G8_DB_Lang_Proyecto/View/AdmCines.php"
                                >
                                    Cines
                                </a>
                            </li>
                            <li>
                                <a
                                    class="dropdown-item"
                                    href="/G8_DB_Lang_Proyecto/View/AdmSalas.php"
                                >
                                    Salas
                                </a>
                            </li>
                            <li>
                                <a
                                    class="dropdown-item"
                                    href="/G8_DB_Lang_Proyecto/View/AdmAsientos.php"
                                >
                                    Asientos
                                </a>
                            </li>
                            <li>
                                <a
                                    class="dropdown-item"
                                    href="/G8_DB_Lang_Proyecto/View/AdmUsuarios.php"
                                >
                                    Usuarios
                                </a>
                            </li>
                        </ul>

                    </li>
                    ';
                    }
    //si estoy logueado, tengo boton de salir, sino de loguear
    //if (isset($_SESSION["ID_Cliente"])) {

        echo '
    <li class="nav-item ms-lg-3">
        <a
            class="login-icon"
            href="/G8_DB_Lang_Proyecto/View/MiCuenta.php"
            title="Mi Cuenta"
            aria-label="Mi Cuenta">👤</a>
    </li>
    <li class="nav-item ms-lg-3">
        <form action="/G8_DB_Lang_Proyecto/Controller/ClienteController.php" method="POST">
            <button id="btnSalir" name="btnSalir" type="submit"
                class="btn btn-sm bg-transparent border-0 text-start py-1 fs-6 nav-link">
                <i class="fa-solid fa-right-from-bracket me-2"></i>
                Cerrar Sesión
            </button>
        </form>
    </li>';
    } else {

        echo '
    <li class="nav-item ms-lg-3">
        <a
            class="text-decoration-none text-reset nav-link"
            href="/G8_DB_Lang_Proyecto/View/IniciarSesion.php"
            title="Iniciar sesión"
            aria-label="Iniciar Sesión">
            Iniciar Sesión
        </a>
    </li>';
    }

    echo '
                </ul>
            </div>
        </div>
    </nav>
    ';
}

function Footer()
{
    echo '
        <footer id="contacto" class="footer">
            <div class="container">
                <div class="row text-center">

                    <div class="col-md-4 mb-4">
                        <h4>Contacto</h4>
                        <p>📍 Costa Rica</p>
                        <p>📞 +506 8888-8888</p>
                        <p>✉️ cine@goldenframe.com</p>
                    </div>

                    <div class="col-md-4 mb-4">
                        <h4>Golden Frame</h4>

                        <p>
                            Tu cine para vivir historias en pantalla grande.
                        </p>

                        <div class="redes">
                            <a href="#">f</a>
                            <a href="#">ig</a>
                            <a href="#">x</a>
                        </div>
                    </div>

                    <div class="col-md-4 mb-4">
                        <h4>Horario</h4>
                        <p>Lunes a Domingo</p>
                        <p>11:00 AM - 11:00 PM</p>
                    </div>

                </div>

                <p class="text-center mb-0">
                    © 2026 Golden Frame Cinemas
                </p>
            </div>
        </footer>
    ';
}
