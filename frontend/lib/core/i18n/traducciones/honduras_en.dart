/// Traducciones al inglés de Coordinador: ruta Honduras, derivaciones locales y reabrir la evaluación (F4).
/// Cada área tiene su propio archivo para que los cambios en paralelo no choquen.
const Map<String, String> hondurasEnglish = {
  // Sección del caso y siguiente paso tras decidir la ruta
  'Ruta de atención': 'Care route',
  'Ruta decidida': 'Decided route',
  'Estado actualizado del caso': 'Updated case status',
  'Citas en Honduras': 'Appointments in Honduras',
  'Derivar a un proveedor local': 'Refer to a local provider',
  'Programar nueva cita': 'Schedule a new appointment',
  'Reprogramar con otro proveedor': 'Reschedule with another provider',
  'Reabrir la evaluación de ruta': 'Reopen the route evaluation',
  'Gestionar cita': 'Manage appointment',
  'Reemplaza una cita anterior.': 'Replaces an earlier appointment.',
  'Evaluación reabierta. Registra una nueva decisión de ruta en "Confirmar destino".':
      'Evaluation reopened. Record a new route decision in "Confirm destination".',
  'Siguiente paso: programar la cita en Honduras':
      'Next step: schedule the appointment in Honduras',
  'La ruta Honduras quedó registrada. El caso sigue en evaluación hasta que programes la cita con un proveedor local.':
      'The Honduras route was recorded. The case stays in evaluation until you schedule the appointment with a local provider.',
  'La cita quedó programada y el caso está derivado a un proveedor local.':
      'The appointment was scheduled and the case is referred to a local provider.',
  'Programar cita con un proveedor local':
      'Schedule an appointment with a local provider',
  'Cita programada': 'Appointment scheduled',

  // Rutas, estados y tipos
  'Atención en Honduras': 'Care in Honduras',
  'Hospital Shriners México': 'Shriners Hospital Mexico',
  'Programa internacional': 'International program',
  'Sin decidir': 'Not decided',
  'En evaluación': 'In evaluation',
  'Derivado a atención en Honduras': 'Referred for care in Honduras',
  'Atendido en Honduras': 'Seen in Honduras',
  'Preparando el paquete para el exterior':
      'Preparing the package for care abroad',
  'Denegada': 'Declined',
  'Programada': 'Scheduled',
  'Atendida': 'Attended',
  'No asistió': 'Did not attend',
  'Cancelada': 'Cancelled',
  'Hospital público': 'Public hospital',
  'Hospital privado': 'Private hospital',
  'Clínica': 'Clinic',
  'Jornada médica': 'Medical outreach day',

  // Explicaciones según el estado (lenguaje claro, nunca un diagnóstico)
  'Ruta Honduras decidida. Falta programar la cita con un proveedor local; el caso sigue en evaluación hasta entonces.':
      'Honduras route decided. The appointment with a local provider still needs to be scheduled; the case stays in evaluation until then.',
  'El caso está derivado a un proveedor local. Registra el resultado cuando ocurra la cita.':
      'The case is referred to a local provider. Record the outcome once the appointment takes place.',
  'No hay una cita vigente. Programa una nueva cita o reabre la evaluación de ruta.':
      'There is no current appointment. Schedule a new appointment or reopen the route evaluation.',
  'El niño fue atendido en Honduras. El seguimiento del caso terminó.':
      'The child was seen in Honduras. Follow-up for this case is complete.',
  'El caso prepara el paquete para el exterior. Si hace falta, puedes reabrir la evaluación de ruta.':
      'The case is preparing its package for care abroad. If needed, you can reopen the route evaluation.',
  'Shriners no aceptó el caso. Puedes reabrir la evaluación para buscar atención en Honduras.':
      'Shriners did not accept the case. You can reopen the evaluation to look for care in Honduras.',
  'Historial de citas en Honduras del caso.':
      'History of this case\'s appointments in Honduras.',

  // Derivar o reprogramar
  'Derivar a Honduras': 'Refer in Honduras',
  'Nueva cita': 'New appointment',
  'Derivar a atención en Honduras': 'Refer for care in Honduras',
  'Elige un proveedor local y la fecha de la cita.':
      'Choose a local provider and the appointment date.',
  'La derivación coordina una cita con un proveedor local. No es un diagnóstico ni una promesa de tratamiento.':
      'A referral arranges an appointment with a local provider. It is not a diagnosis or a promise of treatment.',
  'Al guardar, la cita programada actual se cancela y se reemplaza por esta.':
      'When you save, the current scheduled appointment is cancelled and replaced by this one.',
  'Especialidad necesaria': 'Specialty needed',
  'Departamento del proveedor': 'Provider department',
  'Todos los departamentos': 'All departments',
  'Proveedor local': 'Local provider',
  'Elige primero la especialidad para ver los proveedores que la atienden.':
      'Choose the specialty first to see the providers that offer it.',
  'No hay proveedores locales activos con esa especialidad en el departamento elegido. Prueba con otro departamento. Si no hay ninguno, la evaluación puede cambiar de ruta.':
      'There are no active local providers with that specialty in the selected department. Try another department. If there are none, the evaluation can change the route.',
  'Elegir la fecha de la cita': 'Choose the appointment date',
  'Fecha de la cita': 'Appointment date',
  'Hora de la cita': 'Appointment time',
  'Agregar hora (opcional)': 'Add a time (optional)',
  'Quitar la hora': 'Remove the time',
  'Observaciones para la cita (opcional)':
      'Notes for the appointment (optional)',
  'Derivar y programar la cita': 'Refer and schedule the appointment',
  'Guardando…': 'Saving…',
  'Elige la especialidad, el proveedor y la fecha de la cita.':
      'Choose the specialty, the provider and the appointment date.',
  'Proveedor': 'Provider',
  'Especialidad': 'Specialty',
  'Teléfono': 'Phone',
  'Observaciones': 'Notes',
  'Confirmar derivación': 'Confirm referral',
  'Confirmar nueva cita': 'Confirm new appointment',
  'Derivar': 'Refer',
  'La cita programada actual se cancelará y la familia recibirá un aviso con la nueva fecha y el lugar.':
      'The current scheduled appointment will be cancelled and the family will receive a notice with the new date and place.',
  'El caso pasará a "Derivado a atención en Honduras" y la familia recibirá un aviso con la fecha y el lugar de la cita.':
      'The case will move to "Referred for care in Honduras" and the family will receive a notice with the appointment date and place.',
  'La familia recibirá un aviso con la nueva fecha y el lugar de la cita.':
      'The family will receive a notice with the new appointment date and place.',
  'Cita programada. Se avisará a la familia.':
      'Appointment scheduled. The family will be notified.',
  'Nueva cita programada. Se avisará a la familia.':
      'New appointment scheduled. The family will be notified.',

  // Gestionar una cita
  'Cita en Honduras': 'Appointment in Honduras',
  'Cambia la fecha u hora, o registra el resultado de la cita.':
      'Change the date or time, or record the outcome of the appointment.',
  'Observaciones de la cita': 'Appointment notes',
  'Cambiar fecha u hora': 'Change date or time',
  'Guardar cambios de la cita': 'Save appointment changes',
  'No hay cambios para guardar.': 'There are no changes to save.',
  'Confirmar cambio de cita': 'Confirm appointment change',
  'La familia recibirá un aviso con la nueva fecha y hora.':
      'The family will receive a notice with the new date and time.',
  'Guardar cambios': 'Save changes',
  'Cita actualizada.': 'Appointment updated.',
  'Registrar el resultado': 'Record the outcome',
  'El niño fue atendido en la cita.': 'The child was seen at the appointment.',
  'La familia no llegó a la cita.':
      'The family did not arrive at the appointment.',
  'La cita no se realizará.': 'The appointment will not take place.',
  'Volver a evaluar la ruta': 'Evaluate the route again',
  'Quita la ruta decidida y el caso vuelve a evaluación. Si no lo marcas, el caso sigue derivado a Honduras para programar otra cita.':
      'Removes the decided route and the case returns to evaluation. If you leave it unchecked, the case stays referred in Honduras so another appointment can be scheduled.',
  'Registrar resultado': 'Record outcome',
  'Cancelar la cita': 'Cancel the appointment',
  'Resultado de la cita registrado.': 'Appointment outcome recorded.',
  'Resultado registrado. El caso volvió a evaluación.':
      'Outcome recorded. The case returned to evaluation.',
  '¿Registrar que el niño fue atendido en esta cita? El caso pasará a "Atendido en Honduras" y el seguimiento terminará.':
      'Record that the child was seen at this appointment? The case will move to "Seen in Honduras" and follow-up will end.',
  '¿Registrar que no asistió a la cita y volver a evaluar la ruta? Se quitará la ruta decidida y el caso volverá a evaluación.':
      'Record that the child did not attend and evaluate the route again? The decided route will be removed and the case will return to evaluation.',
  '¿Registrar que no asistió a la cita? El caso seguirá derivado a Honduras para programar una nueva cita. Este cambio no envía un aviso a la familia.':
      'Record that the child did not attend? The case will stay referred in Honduras so a new appointment can be scheduled. This change does not send a notice to the family.',
  '¿Cancelar esta cita y volver a evaluar la ruta? Se quitará la ruta decidida y el caso volverá a evaluación.':
      'Cancel this appointment and evaluate the route again? The decided route will be removed and the case will return to evaluation.',
  '¿Cancelar esta cita? El caso seguirá derivado a Honduras para programar una nueva cita. Este cambio no envía un aviso a la familia.':
      'Cancel this appointment? The case will stay referred in Honduras so a new appointment can be scheduled. This change does not send a notice to the family.',

  // Reabrir la evaluación
  'El caso volverá a "En evaluación", sin ruta decidida, y la cita programada se cancelará. Después podrás registrar una nueva decisión de ruta.':
      'The case will return to "In evaluation" without a decided route, and the scheduled appointment will be cancelled. You can then record a new route decision.',
  'El caso volverá a "En evaluación", sin ruta ni paquete decididos. Después podrás registrar una nueva decisión de ruta.':
      'The case will return to "In evaluation" without a decided route or package. You can then record a new route decision.',
  'El caso volverá a "En evaluación" para buscar atención en Honduras u otra ruta.':
      'The case will return to "In evaluation" to look for care in Honduras or another route.',
  'Motivo de la reapertura': 'Reason for reopening',
  'Mínimo 10 caracteres. Queda en la bitácora del caso.':
      'At least 10 characters. It is kept in the case log.',
  'Escribe al menos 10 caracteres.': 'Write at least 10 characters.',
  'Reabrir evaluación': 'Reopen evaluation',
  'Reabriendo…': 'Reopening…',

  // Errores del backend
  'Primero registra la decisión de ruta Honduras para este caso.':
      'First record the Honduras route decision for this case.',
  'El estado actual del caso no permite programar una cita. Actualiza la información.':
      'The current case status does not allow scheduling an appointment. Refresh the information.',
  'El proveedor ya no está activo o no atiende esa especialidad. Elige otro proveedor.':
      'The provider is no longer active or does not offer that specialty. Choose another provider.',
  'La fecha de la cita no puede ser anterior a hoy.':
      'The appointment date cannot be earlier than today.',
  'Faltan documentos obligatorios para la atención en Honduras. Revísalos en "Documentos y validación" antes de derivar.':
      'Required documents for care in Honduras are missing. Review them in "Documents and validation" before referring.',
  'Esta cita ya fue reemplazada o el caso ya no está derivado. Actualiza la información.':
      'This appointment was already replaced or the case is no longer referred. Refresh the information.',
  'Esta cita ya no está programada. Actualiza la información.':
      'This appointment is no longer scheduled. Refresh the information.',
  'La evaluación solo se reabre si el caso está derivado a Honduras, preparando el paquete para el exterior o denegado.':
      'The evaluation can only be reopened if the case is referred in Honduras, preparing the package for care abroad, or declined.',
  'Algunos datos no son válidos. Revisa el formulario e inténtalo de nuevo.':
      'Some information is not valid. Review the form and try again.',
  'No se encontró el caso o la cita. Actualiza la información.':
      'The case or appointment was not found. Refresh the information.',
  'Tu usuario no tiene permiso para esta acción.':
      'Your user does not have permission for this action.',
};
