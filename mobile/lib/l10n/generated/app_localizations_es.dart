// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Gimnasio';

  @override
  String get commonRetry => 'Reintentar';

  @override
  String get commonLoading => 'Cargando…';

  @override
  String get commonEmpty => 'No hay nada aquí todavía.';

  @override
  String get commonComingSoon => 'Esta sección estará disponible pronto.';

  @override
  String get splashRestoreFailed => 'No pudimos abrir tu sesión.';

  @override
  String get loginTitle => 'Iniciar sesión';

  @override
  String get loginSubtitle => 'Ingresa con tu número de teléfono.';

  @override
  String get loginCountryCodeLabel => 'Código de país';

  @override
  String get loginPhoneLabel => 'Teléfono';

  @override
  String get loginPhoneHint => '71234567';

  @override
  String get loginPasswordLabel => 'Contraseña';

  @override
  String get loginShowPassword => 'Mostrar contraseña';

  @override
  String get loginHidePassword => 'Ocultar contraseña';

  @override
  String get loginSubmit => 'Ingresar';

  @override
  String get loginModeMember => 'Soy socio';

  @override
  String get loginModeStaff => 'Personal';

  @override
  String get loginCodeSubtitle =>
      'Ingresa el código que te dio recepción. Solo lo necesitas una vez.';

  @override
  String get loginStaffSubtitle => 'Administradores, entrenadores y kiosko.';

  @override
  String get loginCodeLabel => 'Código de activación';

  @override
  String get loginCodeInvalid => 'El código tiene 4 letras o números.';

  @override
  String get loginUseCodeHint =>
      'Los socios ingresan con el código que les da recepción.';

  @override
  String get loginSessionReplaced =>
      'Tu cuenta se abrió en otro teléfono. Pide un código nuevo en recepción para usarla aquí.';

  @override
  String get changePasswordTitle => 'Cambiar contraseña';

  @override
  String get changePasswordForcedInfo =>
      'Por seguridad, crea una contraseña nueva antes de continuar.';

  @override
  String get changePasswordCurrentLabel => 'Contraseña actual';

  @override
  String get changePasswordNewLabel => 'Contraseña nueva';

  @override
  String get changePasswordConfirmLabel => 'Repite la contraseña nueva';

  @override
  String get changePasswordSubmit => 'Guardar contraseña';

  @override
  String get changePasswordSuccess => 'Contraseña actualizada.';

  @override
  String get passwordStrengthHint =>
      'Usa al menos 8 caracteres y combina letras, números y símbolos.';

  @override
  String get passwordStrengthWeak => 'Seguridad: débil';

  @override
  String get passwordStrengthMedium => 'Seguridad: media';

  @override
  String get passwordStrengthStrong => 'Seguridad: fuerte';

  @override
  String get validationRequired => 'Este campo es obligatorio.';

  @override
  String get validationPhoneInvalid => 'Ingresa un número de teléfono válido.';

  @override
  String get validationPhoneBolivia =>
      'Los números de Bolivia tienen 8 dígitos (empiezan con 2 a 7).';

  @override
  String validationPasswordTooShort(int min) {
    return 'Debe tener al menos $min caracteres.';
  }

  @override
  String get validationPasswordsDontMatch => 'Las contraseñas no coinciden.';

  @override
  String get validationPasswordSameAsCurrent =>
      'La nueva contraseña debe ser distinta de la actual.';

  @override
  String get logout => 'Cerrar sesión';

  @override
  String homeGreeting(String name) {
    return 'Hola, $name';
  }

  @override
  String get homeAdminTitle => 'Administración';

  @override
  String get homeTrainerTitle => 'Mis alumnos';

  @override
  String get homeMemberTitle => 'Inicio';

  @override
  String get homeKioskTitle => 'Modo kiosco';

  @override
  String get roleAdmin => 'Administrador';

  @override
  String get roleTrainer => 'Entrenador';

  @override
  String get roleMember => 'Socio';

  @override
  String get roleKiosk => 'Kiosco';

  @override
  String get tierBasic => 'Basic';

  @override
  String get tierPlus => 'Plus';

  @override
  String get tierPremium => 'Premium';

  @override
  String membershipDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Te quedan $count días',
      one: 'Te queda 1 día',
      zero: 'Último día',
    );
    return '$_temp0';
  }

  @override
  String get membershipExpired => 'Membresía vencida — acércate a recepción';

  @override
  String membershipEndDate(String date) {
    return 'Vence el $date';
  }

  @override
  String get membershipNone => 'No tienes una membresía registrada.';

  @override
  String get errorNetwork =>
      'Sin conexión. Revisa tu internet e intenta de nuevo.';

  @override
  String get errorTimeout =>
      'El servidor tardó demasiado en responder. Intenta de nuevo.';

  @override
  String get errorUnknown => 'Ocurrió un error inesperado. Intenta de nuevo.';

  @override
  String get errorValidation => 'Los datos enviados no son válidos.';

  @override
  String get errorBadRequest => 'La solicitud no es válida.';

  @override
  String get errorUnauthorized => 'Tu sesión expiró. Inicia sesión de nuevo.';

  @override
  String get errorForbidden => 'No tienes permiso para realizar esta acción.';

  @override
  String get errorNotFound => 'No se encontró lo que buscabas.';

  @override
  String get errorConflict =>
      'La operación entra en conflicto con el estado actual.';

  @override
  String get errorTooManyRequests =>
      'Demasiados intentos. Espera un momento e intenta de nuevo.';

  @override
  String get errorServer =>
      'El servidor tuvo un problema. Intenta de nuevo más tarde.';

  @override
  String get errorInvalidCredentials => 'Teléfono o contraseña incorrectos.';

  @override
  String get errorInvalidActivationCode =>
      'El código no es válido o ya venció. Pide uno nuevo en recepción.';

  @override
  String get errorPasswordChangeRequired =>
      'Debes cambiar tu contraseña antes de continuar.';

  @override
  String get errorAccountInactive =>
      'Tu cuenta está desactivada. Acércate a recepción.';

  @override
  String get errorPhoneAlreadyExists =>
      'Ya existe una cuenta con ese número de teléfono.';

  @override
  String get errorEmailAlreadyExists => 'Ya existe una cuenta con ese correo.';

  @override
  String get errorWrongCurrentPassword =>
      'La contraseña actual no es correcta.';

  @override
  String get errorPasswordUnchanged =>
      'La nueva contraseña debe ser distinta de la actual.';

  @override
  String get errorLastActiveAdmin =>
      'Debe existir al menos un administrador activo.';

  @override
  String get errorAmountNoteRequired =>
      'Si el monto cambia respecto al sugerido, debes agregar una nota.';

  @override
  String get errorMembershipExpired =>
      'La membresía está vencida. Acércate a recepción para renovar.';

  @override
  String get errorStartDateOutOfRange =>
      'La fecha de inicio debe estar entre 7 días antes y 30 días después de hoy.';

  @override
  String get errorTierUnchanged => 'El socio ya tiene ese plan.';

  @override
  String get errorDateRangeInvalid => 'El rango de fechas no es válido.';

  @override
  String get errorPaymentAlreadyVoided => 'Este pago ya fue anulado.';

  @override
  String get errorPaymentMethodRequired => 'Indica el método de pago.';

  @override
  String get errorDowngradeHasNoCharge => 'Bajar de plan no tiene cobro.';

  @override
  String get errorNoMembership => 'No hay una membresía registrada.';

  @override
  String get errorQrTokenInvalid => 'Código no válido, vuelve a escanear.';

  @override
  String get errorQrTokenExpired => 'Código vencido, escanea de nuevo.';

  @override
  String get errorTierRequired =>
      'Tu plan de membresía no incluye esta función.';

  @override
  String get errorSessionAlreadyOpen => 'Ya tienes un entrenamiento en curso.';

  @override
  String get commonCancel => 'Cancelar';

  @override
  String get commonConfirm => 'Confirmar';

  @override
  String get commonSave => 'Guardar';

  @override
  String get commonContinue => 'Continuar';

  @override
  String get commonBack => 'Atrás';

  @override
  String get commonDone => 'Listo';

  @override
  String get commonSaved => 'Cambios guardados.';

  @override
  String get commonNotSet => '—';

  @override
  String get navDashboard => 'Dashboard';

  @override
  String get navMembers => 'Socios';

  @override
  String get navCheckins => 'Ingresos';

  @override
  String get navPlans => 'Planes';

  @override
  String get navMore => 'Más';

  @override
  String get membersSearchHint => 'Buscar por nombre o teléfono';

  @override
  String get filterActive => 'Activos';

  @override
  String get filterExpiring => 'Por vencer';

  @override
  String get filterExpired => 'Vencidos';

  @override
  String get filterInactive => 'Inactivos';

  @override
  String get membersEmpty => 'No hay socios con estos filtros.';

  @override
  String get membersNew => 'Nuevo socio';

  @override
  String memberDaysLeftShort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días',
      one: '1 día',
    );
    return '$_temp0';
  }

  @override
  String memberExpiredAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Vencido hace $count días',
      one: 'Vencido hace 1 día',
      zero: 'Vencido',
    );
    return '$_temp0';
  }

  @override
  String get memberInactive => 'Inactivo';

  @override
  String memberLastCheckin(String date) {
    return 'Último ingreso: $date';
  }

  @override
  String get memberNoCheckins => 'Sin ingresos';

  @override
  String get memberTabMembership => 'Membresía';

  @override
  String get memberTabPayments => 'Pagos';

  @override
  String get memberTabCheckins => 'Ingresos';

  @override
  String get memberTabProfile => 'Datos';

  @override
  String get memberCall => 'Llamar';

  @override
  String get memberWhatsApp => 'WhatsApp';

  @override
  String get membershipStart => 'Inicio';

  @override
  String get membershipEnd => 'Vence';

  @override
  String membershipNextTier(String tier, String date) {
    return 'Plan $tier desde el $date';
  }

  @override
  String get actionRenew => 'Renovar';

  @override
  String get actionChangeTier => 'Cambiar plan';

  @override
  String get changeTierExpiredHint =>
      'La membresía está vencida: renueva para cambiar de plan.';

  @override
  String get paymentKindNew => 'Inscripción';

  @override
  String get paymentKindRenewal => 'Renovación';

  @override
  String get paymentKindUpgrade => 'Cambio de plan';

  @override
  String paymentMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count meses',
      one: '1 mes',
      zero: 'sin meses',
    );
    return '$_temp0';
  }

  @override
  String paymentRecordedBy(String name, String date) {
    return 'Registrado por $name · $date';
  }

  @override
  String paymentVoided(String reason) {
    return 'Anulado: $reason';
  }

  @override
  String get paymentVoid => 'Anular';

  @override
  String get paymentsEmpty => 'No hay pagos en estas fechas.';

  @override
  String get voidTitle => 'Anular pago';

  @override
  String get voidInfo =>
      'El pago queda registrado como anulado y las fechas de la membresía se recalculan.';

  @override
  String get voidReasonLabel => 'Motivo';

  @override
  String get voidDone => 'Pago anulado. Fechas recalculadas.';

  @override
  String get checkinsEmpty => 'Todavía no registró ingresos.';

  @override
  String get profileFirstName => 'Nombre';

  @override
  String get profileLastName => 'Apellido';

  @override
  String get profilePhone => 'Teléfono';

  @override
  String get profileEmail => 'Correo (opcional)';

  @override
  String get profileBirthDate => 'Fecha de nacimiento';

  @override
  String get profileGender => 'Género';

  @override
  String get profileEmergencyContact => 'Contacto de emergencia';

  @override
  String get profileMedicalNotes => 'Notas médicas';

  @override
  String get genderMale => 'Masculino';

  @override
  String get genderFemale => 'Femenino';

  @override
  String get genderOther => 'Otro';

  @override
  String get actionEdit => 'Editar datos';

  @override
  String get actionActivationCode => 'Código de activación';

  @override
  String get activationCodeConfirm =>
      'Se generará un código nuevo para abrir la cuenta en un teléfono. Cuando lo use, el teléfono actual se cerrará. ¿Continuar?';

  @override
  String memberActivatedAt(String date) {
    return 'App activada el $date';
  }

  @override
  String get memberNotActivated => 'App sin activar';

  @override
  String get actionDeactivate => 'Desactivar';

  @override
  String get actionReactivate => 'Reactivar';

  @override
  String get deactivateConfirm =>
      'La cuenta no podrá ingresar ni usar la app. ¿Desactivar?';

  @override
  String get reactivateConfirm => '¿Reactivar esta cuenta?';

  @override
  String get memberDeactivated => 'Cuenta desactivada.';

  @override
  String get memberReactivated => 'Cuenta reactivada.';

  @override
  String get editMemberTitle => 'Editar socio';

  @override
  String get fieldTier => 'Plan';

  @override
  String tierWithPrice(String price) {
    return '$price/mes';
  }

  @override
  String get fieldMonths => 'Meses';

  @override
  String get monthsOther => 'Otro';

  @override
  String get fieldStartDate => 'Fecha de inicio';

  @override
  String get startDateRangeHint =>
      'Entre 7 días antes y 30 días después de hoy.';

  @override
  String get fieldAmount => 'Monto (Bs)';

  @override
  String get fieldMethod => 'Método de pago';

  @override
  String get fieldNote => 'Nota';

  @override
  String get noteRequiredHint =>
      'Obligatoria si el monto cambia respecto al sugerido.';

  @override
  String get validationNoteRequired =>
      'Agrega una nota: el monto es distinto al sugerido.';

  @override
  String get validationAmountInvalid =>
      'Ingresa un monto válido (máximo 2 decimales).';

  @override
  String get validationEmailInvalid => 'Correo no válido.';

  @override
  String validationIntRange(int min, int max) {
    return 'Ingresa un número entre $min y $max.';
  }

  @override
  String get methodCash => 'Efectivo';

  @override
  String get methodTransfer => 'Transferencia';

  @override
  String get methodQr => 'QR';

  @override
  String get methodCard => 'Tarjeta';

  @override
  String get methodOther => 'Otro';

  @override
  String suggestedAmount(String amount) {
    return 'Monto sugerido: $amount';
  }

  @override
  String newPeriod(String start, String end) {
    return 'Nuevo periodo: $start – $end';
  }

  @override
  String get tierAppliesNow => 'El plan nuevo se aplica desde hoy.';

  @override
  String tierAppliesScheduled(String date) {
    return 'El plan nuevo se aplica desde el $date.';
  }

  @override
  String get applyTierNowLabel => 'Aplicar el plan nuevo desde hoy';

  @override
  String get renewTitle => 'Renovar membresía';

  @override
  String get renewConfirm => 'Confirmar pago';

  @override
  String get renewDone => 'Pago registrado.';

  @override
  String get tierChangeTitle => 'Cambiar plan';

  @override
  String tierChangeCurrent(String tier) {
    return 'Plan actual: $tier';
  }

  @override
  String get tierChangeTarget => 'Nuevo plan';

  @override
  String tierChangeUpgradeInfo(int days, String amount) {
    return 'Cargo prorrateado sugerido por $days días restantes: $amount';
  }

  @override
  String get tierChangeDowngradeWarning =>
      'Bajar de plan se aplica de inmediato y no tiene reembolso.';

  @override
  String get tierChangePremiumWarning =>
      'Al dejar Premium se quita el entrenador asignado.';

  @override
  String get tierChangeConfirm => 'Confirmar cambio';

  @override
  String get tierChangeDone => 'Plan actualizado.';

  @override
  String get newMemberTitle => 'Nuevo socio';

  @override
  String get stepPersonal => 'Datos personales';

  @override
  String get stepMembership => 'Membresía';

  @override
  String get stepPayment => 'Pago';

  @override
  String get stepSummary => 'Resumen';

  @override
  String get newMemberConfirm => 'Crear socio';

  @override
  String get tempPasswordTitle => 'Contraseña temporal';

  @override
  String tempPasswordCreated(String name) {
    return 'Cuenta lista: $name';
  }

  @override
  String tempPasswordUser(String phone) {
    return 'Usuario: $phone';
  }

  @override
  String get tempPasswordWarning =>
      'Esta contraseña se muestra una sola vez. Cópiala o compártela ahora. Se pedirá cambiarla al ingresar.';

  @override
  String get tempPasswordCopy => 'Copiar';

  @override
  String get tempPasswordCopied => 'Contraseña copiada.';

  @override
  String get tempPasswordShare => 'Compartir por WhatsApp';

  @override
  String tempPasswordShareText(String name, String phone, String password) {
    return 'Hola $name, ya puedes ingresar a la app del gimnasio.\nUsuario: $phone\nContraseña temporal: $password\nTe pedirá cambiarla al entrar.';
  }

  @override
  String get activationTitle => 'Código de activación';

  @override
  String activationCreated(String name) {
    return 'Cuenta lista: $name';
  }

  @override
  String get activationHowTo =>
      'El socio instala la app, elige «Soy socio» y escribe este código. Sirve una sola vez.';

  @override
  String activationExpiresIn(String time) {
    return 'Vence en $time';
  }

  @override
  String get activationExpired => 'El código venció. Genera otro.';

  @override
  String get activationNew => 'Generar otro código';

  @override
  String get activationCopied => 'Código copiado.';

  @override
  String activationShareText(String name, String code) {
    return 'Hola $name, ya puedes usar la app del gimnasio.\nAbre la app, elige «Soy socio» y escribe el código: $code\nVence en 15 minutos y sirve una sola vez.';
  }

  @override
  String get memberLogoutConfirm =>
      'Para volver a entrar necesitarás un código nuevo de recepción. ¿Cerrar sesión?';

  @override
  String get morePricing => 'Precios';

  @override
  String get moreStaff => 'Personal';

  @override
  String get moreReports => 'Reportes';

  @override
  String get moreSettings => 'Configuración del gimnasio';

  @override
  String get moreProfile => 'Mi perfil';

  @override
  String get pricingInfo =>
      'Precio mensual de cada plan. Cambiarlo no afecta pagos anteriores.';

  @override
  String pricingMonthly(String tier) {
    return '$tier (Bs por mes)';
  }

  @override
  String get staffAll => 'Todos';

  @override
  String get staffShowInactive => 'Mostrar inactivos';

  @override
  String get staffEmpty => 'No hay cuentas.';

  @override
  String get staffNew => 'Nueva cuenta';

  @override
  String get newStaffTitle => 'Nueva cuenta de personal';

  @override
  String get fieldRole => 'Rol';

  @override
  String get staffCreate => 'Crear cuenta';

  @override
  String get settingsGymName => 'Nombre del gimnasio';

  @override
  String get settingsCooldown => 'Minutos entre ingresos (evita duplicados)';

  @override
  String get settingsInsideWindow => 'Minutos que cuentan como \"adentro\"';

  @override
  String get settingsCountryCode => 'Código de país por defecto';

  @override
  String get settingsTimezone => 'Zona horaria';

  @override
  String get settingsTimezoneHint => 'Se configura en el servidor.';

  @override
  String get dashboardCheckinsToday => 'Ingresos hoy';

  @override
  String get dashboardInsideNow => 'Adentro ahora';

  @override
  String get dashboardActiveMembers => 'Socios activos';

  @override
  String get dashboardExpiring => 'Vencen en 7 días';

  @override
  String get dashboardExpired => 'Vencidos (últimos 30 días)';

  @override
  String get dashboardRevenue => 'Cobrado este mes';

  @override
  String dashboardRevenueLastMonth(String amount) {
    return 'Mes pasado: $amount';
  }

  @override
  String dashboardRevenueChange(String percent) {
    return '$percent % frente al mes pasado';
  }

  @override
  String get dashboardSeeReports => 'Ver reportes';

  @override
  String get reportsTitle => 'Reportes';

  @override
  String get reportsRange30Days => '30 días';

  @override
  String get reportsRange3Months => '3 meses';

  @override
  String get reportsRange6Months => '6 meses';

  @override
  String get reportsRange12Months => '12 meses';

  @override
  String get reportsRevenue => 'Cobrado';

  @override
  String reportsRevenueTotal(String amount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pagos',
      one: '1 pago',
    );
    return '$amount en $_temp0';
  }

  @override
  String get reportsByTier => 'Por plan';

  @override
  String get reportsByMethod => 'Por método de pago';

  @override
  String get reportsAttendance => 'Ingresos por día';

  @override
  String reportsAttendanceTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ingresos',
      one: '1 ingreso',
      zero: 'Sin ingresos',
    );
    return '$_temp0';
  }

  @override
  String get reportsBusyHours => 'Horas con más gente';

  @override
  String get reportsBusyHoursHint =>
      'Más oscuro = más ingresos. Las horas sin ingresos no se muestran.';

  @override
  String get reportsExpiring => 'Vencen en 7 días';

  @override
  String get reportsExpiringEmpty => 'Nadie vence en los próximos 7 días.';

  @override
  String reportsExpiringMessage(String name, String date) {
    return 'Hola $name, tu membresía del gimnasio vence el $date. ¡Te esperamos para renovar!';
  }

  @override
  String get morePayments => 'Pagos';

  @override
  String get paymentsTitle => 'Pagos';

  @override
  String paymentsRange(String from, String to) {
    return '$from – $to';
  }

  @override
  String get paymentsChangeRange => 'Cambiar fechas';

  @override
  String paymentsTotal(String amount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pagos',
      one: '1 pago',
    );
    return '$amount · $_temp0';
  }

  @override
  String get paymentsTotalHint => 'Sin contar pagos anulados.';

  @override
  String get dashboardRecentCheckins => 'Últimos ingresos';

  @override
  String get dashboardNoCheckins => 'Todavía no hay ingresos.';

  @override
  String get checkinsInsideTab => 'Adentro ahora';

  @override
  String checkinsInsideTabCount(int count) {
    return 'Adentro ahora ($count)';
  }

  @override
  String get checkinsTodayTab => 'Hoy';

  @override
  String checkinsInsideHint(int minutes) {
    return 'Ingresaron en los últimos $minutes minutos.';
  }

  @override
  String get checkinsInsideEmpty => 'Nadie adentro ahora.';

  @override
  String get checkinsTodayEmpty => 'Todavía no hay ingresos hoy.';

  @override
  String get checkinsDenied => 'Rechazado';

  @override
  String checkinsDeniedExpired(String date) {
    return 'membresía vencida el $date';
  }

  @override
  String get checkinsDeniedExpiredShort => 'membresía vencida';

  @override
  String get checkinsDeniedInactive => 'cuenta desactivada';

  @override
  String get checkinsAlertsOn => 'Sonido y vibración activados';

  @override
  String get checkinsAlertsOff => 'Sonido y vibración desactivados';

  @override
  String get kioskScanHint => 'Escanea con la app para ingresar';

  @override
  String get kioskOffline => 'Sin conexión';

  @override
  String get kioskRetrying => 'Reintentando…';

  @override
  String get kioskExitTitle => 'Salir del modo kiosco';

  @override
  String get kioskExitBody =>
      'Ingresa el teléfono y la contraseña de un administrador.';

  @override
  String get kioskExitConfirm => 'Salir';

  @override
  String get kioskExitWrong => 'No son credenciales de un administrador.';

  @override
  String get memberScanButton => 'Escanear para ingresar';

  @override
  String memberExpiredOn(String date) {
    return 'Venció el $date';
  }

  @override
  String memberCheckinsThisMonth(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ingresos este mes',
      one: '1 ingreso este mes',
      zero: 'Sin ingresos este mes',
    );
    return '$_temp0';
  }

  @override
  String get scannerTitle => 'Escanear QR';

  @override
  String get scannerTorch => 'Linterna';

  @override
  String get scannerHint => 'Apunta al código QR de la entrada';

  @override
  String get scannerSending => 'Registrando tu ingreso…';

  @override
  String get scannerExplain =>
      'Para registrar tu ingreso, la app necesita usar la cámara y leer el código QR de la entrada.';

  @override
  String get scannerAllowCamera => 'Permitir cámara';

  @override
  String get scannerDenied =>
      'Sin la cámara no se puede leer el código QR. Puedes permitirla ahora.';

  @override
  String get scannerBlocked =>
      'El permiso de la cámara está bloqueado. Actívalo en la configuración del teléfono.';

  @override
  String get scannerOpenSettings => 'Abrir configuración';

  @override
  String checkinWelcome(String name) {
    return '¡Bienvenido, $name!';
  }

  @override
  String checkinDuplicate(String time) {
    return 'Ya registraste tu ingreso hoy a las $time.';
  }

  @override
  String get checkinEnjoy => 'Listo, ¡buen entrenamiento!';

  @override
  String get checkinGoHome => 'Ir al inicio';

  @override
  String get checkinExpiredTitle => 'Membresía vencida';

  @override
  String get checkinExpiredBody =>
      'Acércate a recepción para renovar y seguir entrenando.';

  @override
  String get checkinInvalidQr => 'Código no válido, vuelve a escanear.';

  @override
  String get checkinScanAgain => 'Escanear de nuevo';

  @override
  String get checkinInactive =>
      'Tu cuenta está desactivada. Acércate a recepción.';

  @override
  String get notificationsTitle => 'Notificaciones';

  @override
  String notificationsUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notificaciones sin leer',
      one: '1 notificación sin leer',
    );
    return '$_temp0';
  }

  @override
  String get notificationsUnreadLabel => 'Sin leer';

  @override
  String get notificationsReadAll => 'Marcar todo como leído';

  @override
  String get notificationsEmpty => 'No tienes notificaciones.';

  @override
  String get pushExplainTitle => 'Activa las notificaciones';

  @override
  String get pushExplainBody =>
      'Te avisaremos cuando tu membresía esté por vencer, cuando registres tu ingreso y cuando haya novedades del gimnasio.';

  @override
  String get pushExplainEnable => 'Activar';

  @override
  String get pushExplainLater => 'Ahora no';
}
