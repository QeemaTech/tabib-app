class EndPoint {
  static const String baseUrl = "https://tabeeb.nodeteam.site/api/v1/";
  static const String socketUrl = "https://tabeeb.nodeteam.site";

  EndPoint._();

  static const String registerPatient = "/auth/patient/register";
  static const String registerDoctor = "/auth/doctor/register";
  static const String login = "/auth/login";
  static const String sendOtp = "/auth/send-otp";
  static const String verifyOtp = "/auth/verify-otp";
  static const String forgotPassword = "/auth/forgot-password";
  static const String verifyResetCode = "/auth/verify-reset-code";
  static const String resetPassword = "/auth/reset-password";
  static const String logout = "/auth/logout";
  static const String patientHealthProfile = "/patient/health-profile";
  static const String patientMedicalInfo =
      "/patient/health-profile/medical-info";
  static const String patientHome = "/patient/home";
  static const String patientDoctorDetails = "/patient/doctors/{id}";
  static const String patientDoctors = "/patient/doctors";
  static const String patientDoctorAvailability =
      "/patient/doctors/{id}/availability";
  static const String patientAppointments = "/patient/appointments";
  static const String patientAppointmentDetails = "/patient/appointments/{id}";
  static const String patientAppointmentReport =
      "/patient/appointments/{id}/report";
  static const String patientAppointmentPrescription =
      "/patient/appointments/{id}/prescription";
  static const String patientPrescriptions = "/patient/prescriptions";
  static const String patientPrescriptionDetails =
      "/patient/prescriptions/{id}";
  static const String patientReports = "/patient/reports";
  static const String patientReportDetails = "/patient/reports/{id}";
  static const String patientCancelAppointment =
      "/patient/appointments/{id}/cancel";
  static const String patientValidateCoupon =
      "/patient/payments/validate-coupon";
  static const String patientPayments = "/patient/payments";
  static const String patientInvoices = "/patient/invoices";
  static const String patientInvoice = "/patient/invoices/{id}";
  static const String patientInvoiceDownload =
      "/patient/invoices/{id}/download";
  static const String patientWallet = "/patient/wallet";
  static const String doctorWallet = "/doctor/wallet";
  static const String doctorWalletTransactions = "/doctor/wallet/transactions";
  static const String doctorWalletWithdrawals = "/doctor/wallet/withdrawals";
  static const String doctorWalletWithdrawalById =
      "/doctor/wallet/withdrawals/{id}";
  static const String doctorDashboard = "/doctor/dashboard";
  static const String doctorPatients = "/doctor/patients";
  static const String doctorAppointments = "/doctor/appointments";
  static const String doctorAppointmentDetails = "/doctor/appointments/{id}";
  static const String doctorAppointmentReport =
      "/doctor/appointments/{id}/report";
  static const String doctorAppointmentPatientFile =
      "/doctor/appointments/{id}/patient-file";
  static const String doctorAppointmentAccept =
      "/doctor/appointments/{id}/accept";
  static const String doctorAppointmentReject =
      "/doctor/appointments/{id}/reject";
  static const String doctorSchedule = "/doctor/schedule";
  static const String doctorSchedulePreview = "/doctor/schedule/preview";
  static const String doctorScheduleDay = "/doctor/schedule/{dayOfWeek}";
  static const String patientProfile = "/patient/profile";
  static const String patientProfileAvatar = "/patient/profile/avatar";
  static const String doctorProfile = "/doctor/profile";
  static const String doctorProfileAvatar = "/doctor/profile/avatar";
  static const String doctorProfilePersonal = "/doctor/profile/personal";
  static const String doctorProfilePractice = "/doctor/profile/practice";
  static const String specialties = "/specialties";
  static const String doctorProfessionalTitles =
      "/doctor/onboarding/professional-titles";
  static const String doctorOnboardingProfessional =
      "/doctor/onboarding/professional";
  static const String doctorOnboardingDocuments =
      "/doctor/onboarding/documents";
  static const String consultations = "/consultations";
  static const String consultationsStart =
      "/consultations/{appointmentId}/start";
  static const String consultationMessages =
      "/consultations/{consultationId}/messages";
  static const String agoraToken = "/agora/token";
  static const String startCall = "/calls/appointment/{appointmentId}/start";
  static const String endCall = "/calls/{callId}/end";
  static const String rejectCall = "/calls/{callId}/reject";
  static const String cancelCall = "/calls/{callId}/cancel";
  static const String registerDevice = "/auth/register-device";
  static const String unregisterDevice = "/auth/register-device";
  static const String patientNotifications = "/patient/notifications";
  static const String patientNotificationsReadAll =
      "/patient/notifications/read-all";
  static const String patientNotificationRead =
      "/patient/notifications/{id}/read";
  static const String doctorNotifications = "/doctor/notifications";
  static const String doctorNotificationsReadAll =
      "/doctor/notifications/read-all";
  static const String doctorNotificationRead =
      "/doctor/notifications/{id}/read";
}
