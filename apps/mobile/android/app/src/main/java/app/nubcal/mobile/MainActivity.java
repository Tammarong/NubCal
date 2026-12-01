package app.nubcal.mobile;

import android.content.pm.PackageManager;
import android.health.connect.AggregateRecordsRequest;
import android.health.connect.AggregateRecordsResponse;
import android.health.connect.HealthConnectException;
import android.health.connect.HealthConnectManager;
import android.health.connect.TimeInstantRangeFilter;
import android.health.connect.datatypes.DistanceRecord;
import android.health.connect.datatypes.StepsRecord;
import android.health.connect.datatypes.units.Length;
import android.os.Build;
import android.os.OutcomeReceiver;
import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;
import java.time.Instant;
import java.util.HashMap;
import java.util.Map;

public final class MainActivity extends FlutterActivity {
    private static final String CHANNEL = "app.nubcal/walking";
    private static final String STEPS = "android.permission.health.READ_STEPS";
    private static final String DISTANCE = "android.permission.health.READ_DISTANCE";
    private static final int PERMISSION_REQUEST = 701;
    private MethodChannel.Result pendingPermission;

    @Override
    public void configureFlutterEngine(FlutterEngine engine) {
        super.configureFlutterEngine(engine);
        new MethodChannel(engine.getDartExecutor().getBinaryMessenger(), CHANNEL)
                .setMethodCallHandler(this::onWalkingCall);
    }

    private void onWalkingCall(MethodCall call, MethodChannel.Result result) {
        switch (call.method) {
            case "checkAccess", "requestAccess", "readDay" -> {
                if (Build.VERSION.SDK_INT < 34) {
                    result.success(call.method.equals("readDay") ? null : "unavailable");
                } else {
                    useHealthConnect(call, result);
                }
            }
            default -> result.notImplemented();
        }
    }

    private void useHealthConnect(MethodCall call, MethodChannel.Result result) {
        HealthConnectManager manager = getSystemService(HealthConnectManager.class);
        if (manager == null) {
            result.success(call.method.equals("readDay") ? null : "unavailable");
            return;
        }
        boolean stepsAllowed = granted(STEPS);
        if (call.method.equals("checkAccess")) {
            result.success(stepsAllowed ? "allowed" : "denied");
        } else if (call.method.equals("requestAccess")) {
            if (stepsAllowed) {
                result.success("allowed");
            } else if (pendingPermission != null) {
                result.success("denied");
            } else {
                pendingPermission = result;
                requestPermissions(new String[]{STEPS, DISTANCE}, PERMISSION_REQUEST);
            }
        } else if (!stepsAllowed) {
            result.error("permission", "Steps permission is required.", null);
        } else {
            Number start = call.argument("start");
            Number end = call.argument("end");
            if (start == null || end == null || start.longValue() >= end.longValue()) {
                result.error("range", "The date range is invalid.", null);
                return;
            }
            TimeInstantRangeFilter range = new TimeInstantRangeFilter.Builder()
                    .setStartTime(Instant.ofEpochMilli(start.longValue()))
                    .setEndTime(Instant.ofEpochMilli(end.longValue()))
                    .build();
            try {
                readSteps(manager, range, result);
            } catch (RuntimeException error) {
                result.error("health_connect", "Could not read steps.", null);
            }
        }
    }

    private boolean granted(String permission) {
        return checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED;
    }

    private void readSteps(HealthConnectManager manager, TimeInstantRangeFilter range,
                           MethodChannel.Result result) {
        var request = new AggregateRecordsRequest.Builder<Long>(range)
                .addAggregationType(StepsRecord.STEPS_COUNT_TOTAL).build();
        manager.aggregate(request, getMainExecutor(), new OutcomeReceiver<>() {
            @Override
            public void onResult(AggregateRecordsResponse<Long> response) {
                Long steps = response.get(StepsRecord.STEPS_COUNT_TOTAL);
                if (steps == null || !granted(DISTANCE)) {
                    result.success(steps == null ? null : Map.of("steps", steps));
                } else {
                    readDistance(manager, range, steps, result);
                }
            }

            @Override
            public void onError(HealthConnectException error) {
                result.error("health_connect", "Could not read steps.", null);
            }
        });
    }

    private void readDistance(HealthConnectManager manager, TimeInstantRangeFilter range,
                              long steps, MethodChannel.Result result) {
        var request = new AggregateRecordsRequest.Builder<Length>(range)
                .addAggregationType(DistanceRecord.DISTANCE_TOTAL).build();
        try {
            manager.aggregate(request, getMainExecutor(), new OutcomeReceiver<>() {
                @Override
                public void onResult(AggregateRecordsResponse<Length> response) {
                    var values = new HashMap<String, Number>();
                    values.put("steps", steps);
                    Length distance = response.get(DistanceRecord.DISTANCE_TOTAL);
                    if (distance != null) values.put("meters", distance.getInMeters());
                    result.success(values);
                }

                @Override
                public void onError(HealthConnectException error) {
                    result.success(Map.of("steps", steps));
                }
            });
        } catch (RuntimeException error) {
            result.success(Map.of("steps", steps));
        }
    }

    @Override
    public void onRequestPermissionsResult(int code, String[] permissions, int[] grants) {
        super.onRequestPermissionsResult(code, permissions, grants);
        if (code == PERMISSION_REQUEST && pendingPermission != null) {
            pendingPermission.success(granted(STEPS) ? "allowed" : "denied");
            pendingPermission = null;
        }
    }
}
