build.gradle.kts (Module: app)

```plaintext
implementation("com.google.android.gms:play-services-code-scanner:16.1.0")
```
-------
 AndroidManifest.xml

```xml
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:tools="http://schemas.android.com/tools">

    <application
        android:allowBackup="true"
        android:dataExtractionRules="@xml/data_extraction_rules"
        android:fullBackupContent="@xml/backup_rules"
        android:icon="@mipmap/ic_launcher"
        android:label="@string/app_name"
        android:roundIcon="@mipmap/ic_launcher_round"
        android:supportsRtl="true"
        android:theme="@style/Theme.TrackMe">
        <activity
            android:name=".MainActivity"
            android:exported="true"
            android:windowSoftInputMode="adjustResize">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />

                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>

        <meta-data
            android:name="com.google.mlkit.vision.DEPENDENCIES"
            android:value="barcode_ui" />

        <activity
            android:name=".TableActivity"
            android:exported="false"
            android:windowSoftInputMode="adjustResize" />
    </application>

</manifest>
----------------
 MainActivity.java

package com.abccollege.trackme;

import android.content.ContentValues; // Used to store values for inserting into database
import android.content.Context; // Provides application environment context
import android.content.Intent; // Used to navigate between activities
import android.database.Cursor; // Used to read query results from database
import android.database.sqlite.SQLiteDatabase; // Class to manage SQLite database operations
import android.database.sqlite.SQLiteOpenHelper; // Helper class to create and upgrade database
import android.os.Bundle; // Used to save and restore activity state
import android.view.View; // Controls visibility and properties of UI views
import android.widget.Button; // UI element for clickable buttons
import android.widget.EditText; // UI element for user text input
import android.widget.LinearLayout; // Layout container for arranging views linearly
import android.widget.TextView; // UI element for displaying text
import androidx.appcompat.app.AppCompatActivity; // Base activity class for modern Android UI
import androidx.appcompat.app.AppCompatDelegate; // Controls app night mode (dark/light theme)
import com.google.mlkit.vision.codescanner.GmsBarcodeScanning; // ML Kit code scanner for reading QR codes
import java.text.SimpleDateFormat; // Formats dates into readable text format
import java.util.Calendar; // Calendar utility for calculating dates
import java.util.GregorianCalendar; // Gregorian calendar class for date calculations
import java.util.Locale; // Defines locale formatting for dates and strings

public class MainActivity extends AppCompatActivity {

    private String equipmentId = "";

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_main);

        DeviceDatabase database = new DeviceDatabase(this);

        // Connect Java with XML components
        Button scanButton = findViewById(R.id.scanButton);
        LinearLayout form = findViewById(R.id.form);
        TextView deviceText = findViewById(R.id.deviceText);
        TextView dateText = findViewById(R.id.dateText);
        EditText nameBox = findViewById(R.id.nameBox);
        Button saveButton = findViewById(R.id.saveButton);
        TextView messageText = findViewById(R.id.messageText);

        // Scan the QR code
        scanButton.setOnClickListener(v -> {
            form.setVisibility(View.GONE);
            messageText.setText("");

            GmsBarcodeScanning.getClient(this).startScan()
                    .addOnSuccessListener(barcode -> {
                        String scannedText =
                                String.valueOf(barcode.getRawValue()).trim();

                        // Search the database
                        if (database.deviceExists(scannedText)) {
                            equipmentId = scannedText;
                            deviceText.setText("Device: " + equipmentId);
                            dateText.setText(
                                    "Date borrowed: " + dateAfterMonths(0));
                            nameBox.setText("");
                            form.setVisibility(View.VISIBLE);
                        } else {
                            messageText.setText(
                                    "Device not found: " + scannedText);
                        }
                    })
                    .addOnFailureListener(error ->
                            messageText.setText(
                                    "Scanner is not ready. Wait a minute "
                                            + "and try again."));
        });

        // Save the borrowing record
        saveButton.setOnClickListener(v -> {
            String name = nameBox.getText().toString().trim();

            // Validate the name
            if (name.isEmpty()) {
                messageText.setText("Please write your name");
            } else {
                String today = dateAfterMonths(0);
                String dueDate = dateAfterMonths(2);

                database.signOut(equipmentId, name, today, dueDate);
                form.setVisibility(View.GONE);
                messageText.setText(
                        "Successfully! " + equipmentId
                                + " is signed out. Due date is " + dueDate);
            }
        });

        // Navigate to TableActivity
        Button queryButton = findViewById(R.id.queryButton);
        queryButton.setOnClickListener(v -> {
            Intent intent = new Intent(MainActivity.this, TableActivity.class);
            startActivity(intent);
        });

        // Dark / Light Mode button
        Button themeButton = findViewById(R.id.themeButton);
        themeButton.setOnClickListener(v -> {
            if (AppCompatDelegate.getDefaultNightMode() == AppCompatDelegate.MODE_NIGHT_YES) {
                AppCompatDelegate.setDefaultNightMode(AppCompatDelegate.MODE_NIGHT_NO);
            } else {
                AppCompatDelegate.setDefaultNightMode(AppCompatDelegate.MODE_NIGHT_YES);
            }
        });
    }

    // Calculate borrowing date and due date
    private String dateAfterMonths(int months) {
        Calendar calendar = new GregorianCalendar();
        calendar.add(Calendar.MONTH, months);
        return new SimpleDateFormat(
                "yyyy-MM-dd", Locale.US).format(calendar.getTime());
    }
}

// SQLITE DATABASE CLASS
class DeviceDatabase extends SQLiteOpenHelper {

    DeviceDatabase(Context context) {
        super(context, "trackme_loans_v2.db", null, 1);
    }

    @Override
    public void onCreate(SQLiteDatabase db) {
        // Create the database table with all columns
        db.execSQL("CREATE TABLE loans ("
                + "user_id TEXT, "
                + "Firstname TEXT, "
                + "Surname TEXT, "
                + "Type TEXT, "
                + "Telephone_number TEXT, "
                + "Email TEXT, "
                + "loan_id INTEGER PRIMARY KEY, "
                + "equipment_id TEXT, "
                + "date_borrowed TEXT, "
                + "length_of_loan_in_months INTEGER, "
                + "status TEXT, "
                + "due_date TEXT, "
                + "date_returned TEXT)");

        // Insert sample records from spreadsheet
        db.execSQL("INSERT INTO loans VALUES ('U01', 'Gafar', 'Shamoon', 'Staff', '0966 50 011 2345', 'gafar.shamoon@cmail.com', 1, 'phone01', '2026-03-01', 4, 'returned', '2026-07-01', '2026-04-14')");
        db.execSQL("INSERT INTO loans VALUES ('U02', 'Kamal', 'Totah', 'Staff', '0966 53 012 2539', 'kamal.totah@cmail.com', 2, 'phone02', '2026-03-12', 4, 'out', '2026-07-12', NULL)");
        db.execSQL("INSERT INTO loans VALUES ('U03', 'Zahra', 'Fakhoury', 'Trainee', '0966 11 011 7834', 'zahra.fakhoury@cmail.com', 3, 'tablet01', '2026-03-13', 2, 'returned', '2026-05-13', '2026-03-31')");
        db.execSQL("INSERT INTO loans VALUES ('U04', 'Bayan', 'Maalouf', 'Trainee', '0966 12 011 2345', 'bayn.maaloof@cmail.com', 4, 'tablet02', '2026-03-14', 2, 'returned', '2026-05-14', '2026-04-02')");
        db.execSQL("INSERT INTO loans VALUES ('U05', 'Nadia', 'Nazari', 'Staff', '0966 16 011 2345', 'nadia.nazari@cmail.com', 5, 'phone03', '2026-03-19', 1, 'out', '2026-04-19', NULL)");
        db.execSQL("INSERT INTO loans VALUES ('U06', 'Saad', 'Mifsud', 'Trainee', '0966 58 013 2345', 'saad.mifsud@cmail.com', 6, 'tablet03', '2026-03-21', 1, 'returned', '2026-04-21', '2026-03-24')");
        db.execSQL("INSERT INTO loans VALUES ('U07', 'Betul', 'Dagher', 'Trainee', '0966 59 011 8133', 'betul.dagher@cmail.com', 7, 'tablet04', '2026-03-22', 1, 'out', '2026-04-22', NULL)");
        db.execSQL("INSERT INTO loans VALUES ('U08', 'Nura', 'Nassar', 'Staff', '0966 51 016 4289', 'nura.nassar@cmail.com', 8, 'phone04', '2026-04-04', 2, 'out', '2026-06-04', NULL)");
        db.execSQL("INSERT INTO loans VALUES ('U09', 'Abdul', 'Haddad', 'Staff', '0966 52 018 5513', 'abdul.haddad@cmail.com', 9, 'phone05', '2026-04-05', 1, 'out', '2026-05-05', NULL)");
        db.execSQL("INSERT INTO loans VALUES ('U10', 'Faizah', 'Basara', 'Staff', '0966 59 011 8253', 'faizah.basara@cmail.com', 10, 'phone06', '2026-04-12', 1, 'out', '2026-05-12', NULL)");
    }

    @Override
    public void onUpgrade(SQLiteDatabase db,
                          int oldVersion, int newVersion) {
        db.execSQL("DROP TABLE IF EXISTS loans");
        onCreate(db);
    }

    // Search for the equipment ID
    boolean deviceExists(String id) {
        Cursor cursor = getReadableDatabase().rawQuery(
                "SELECT equipment_id FROM loans WHERE equipment_id = ?",
                new String[]{id});

        boolean found = cursor.moveToFirst();
        cursor.close();
        return found;
    }

    // Insert a new borrowing record
    void signOut(String id, String name,
                 String borrowed, String due) {
        ContentValues values = new ContentValues();

        values.put("Firstname", name);
        values.put("equipment_id", id);
        values.put("date_borrowed", borrowed);
        values.put("length_of_loan_in_months", 2);
        values.put("status", "out");
        values.put("due_date", due);

        getWritableDatabase().insertOrThrow("loans", null, values);
    }
}


```
------------
DeviceDatabase.java

```java
package com.abccollege.trackme;

import android.content.ContentValues; // Used to store values for inserting into database
import android.content.Context; // Provides application environment context
import android.content.Intent; // Used to navigate between activities
import android.database.Cursor; // Used to read query results from database
import android.database.sqlite.SQLiteDatabase; // Class to manage SQLite database operations
import android.database.sqlite.SQLiteOpenHelper; // Helper class to create and upgrade database
import android.os.Bundle; // Used to save and restore activity state
import android.view.View; // Controls visibility and properties of UI views
import android.widget.Button; // UI element for clickable buttons
import android.widget.EditText; // UI element for user text input
import android.widget.LinearLayout; // Layout container for arranging views linearly
import android.widget.TextView; // UI element for displaying text
import androidx.appcompat.app.AppCompatActivity; // Base activity class for modern Android UI
import androidx.appcompat.app.AppCompatDelegate; // Controls app night mode (dark/light theme)
import com.google.mlkit.vision.codescanner.GmsBarcodeScanning; // ML Kit code scanner for reading QR codes
import java.text.SimpleDateFormat; // Formats dates into readable text format
import java.util.Calendar; // Calendar utility for calculating dates
import java.util.GregorianCalendar; // Gregorian calendar class for date calculations
import java.util.Locale; // Defines locale formatting for dates and strings

public class MainActivity extends AppCompatActivity {

    private String equipmentId = "";

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_main);

        DeviceDatabase database = new DeviceDatabase(this);

        // Connect Java with XML components
        Button scanButton = findViewById(R.id.scanButton);
        LinearLayout form = findViewById(R.id.form);
        TextView deviceText = findViewById(R.id.deviceText);
        TextView dateText = findViewById(R.id.dateText);
        EditText nameBox = findViewById(R.id.nameBox);
        Button saveButton = findViewById(R.id.saveButton);
        TextView messageText = findViewById(R.id.messageText);

        // Scan the QR code
        scanButton.setOnClickListener(v -> {
            form.setVisibility(View.GONE);
            messageText.setText("");

            GmsBarcodeScanning.getClient(this).startScan()
                    .addOnSuccessListener(barcode -> {
                        String scannedText =
                                String.valueOf(barcode.getRawValue()).trim();

                        // Search the database
                        if (database.deviceExists(scannedText)) {
                            equipmentId = scannedText;
                            deviceText.setText("Device: " + equipmentId);
                            dateText.setText(
                                    "Date borrowed: " + dateAfterMonths(0));
                            nameBox.setText("");
                            form.setVisibility(View.VISIBLE);
                        } else {
                            messageText.setText(
                                    "Device not found: " + scannedText);
                        }
                    })
                    .addOnFailureListener(error ->
                            messageText.setText(
                                    "Scanner is not ready. Wait a minute "
                                            + "and try again."));
        });

        // Save the borrowing record
        saveButton.setOnClickListener(v -> {
            String name = nameBox.getText().toString().trim();

            // Validate the name
            if (name.isEmpty()) {
                messageText.setText("Please write your name");
            } else {
                String today = dateAfterMonths(0);
                String dueDate = dateAfterMonths(2);

                database.signOut(equipmentId, name, today, dueDate);
                form.setVisibility(View.GONE);
                messageText.setText(
                        "Successfully! " + equipmentId
                                + " is signed out. Due date is " + dueDate);
            }
        });

        // Navigate to TableActivity
        Button queryButton = findViewById(R.id.queryButton);
        queryButton.setOnClickListener(v -> {
            Intent intent = new Intent(MainActivity.this, TableActivity.class);
            startActivity(intent);
        });

        // Dark / Light Mode button
        Button themeButton = findViewById(R.id.themeButton);
        themeButton.setOnClickListener(v -> {
            if (AppCompatDelegate.getDefaultNightMode() == AppCompatDelegate.MODE_NIGHT_YES) {
                AppCompatDelegate.setDefaultNightMode(AppCompatDelegate.MODE_NIGHT_NO);
            } else {
                AppCompatDelegate.setDefaultNightMode(AppCompatDelegate.MODE_NIGHT_YES);
            }
        });
    }

    // Calculate borrowing date and due date
    private String dateAfterMonths(int months) {
        Calendar calendar = new GregorianCalendar();
        calendar.add(Calendar.MONTH, months);
        return new SimpleDateFormat(
                "yyyy-MM-dd", Locale.US).format(calendar.getTime());
    }
}

// SQLITE DATABASE CLASS
class DeviceDatabase extends SQLiteOpenHelper {

    DeviceDatabase(Context context) {
        super(context, "trackme_loans_v2.db", null, 1);
    }

    @Override
    public void onCreate(SQLiteDatabase db) {
        // Create the database table with all columns
        db.execSQL("CREATE TABLE loans ("
                + "user_id TEXT, "
                + "Firstname TEXT, "
                + "Surname TEXT, "
                + "Type TEXT, "
                + "Telephone_number TEXT, "
                + "Email TEXT, "
                + "loan_id INTEGER PRIMARY KEY, "
                + "equipment_id TEXT, "
                + "date_borrowed TEXT, "
                + "length_of_loan_in_months INTEGER, "
                + "status TEXT, "
                + "due_date TEXT, "
                + "date_returned TEXT)");

        // Insert sample records from spreadsheet
        db.execSQL("INSERT INTO loans VALUES ('U01', 'Gafar', 'Shamoon', 'Staff', '0966 50 011 2345', 'gafar.shamoon@cmail.com', 1, 'phone01', '2026-03-01', 4, 'returned', '2026-07-01', '2026-04-14')");
        db.execSQL("INSERT INTO loans VALUES ('U02', 'Kamal', 'Totah', 'Staff', '0966 53 012 2539', 'kamal.totah@cmail.com', 2, 'phone02', '2026-03-12', 4, 'out', '2026-07-12', NULL)");
        db.execSQL("INSERT INTO loans VALUES ('U03', 'Zahra', 'Fakhoury', 'Trainee', '0966 11 011 7834', 'zahra.fakhoury@cmail.com', 3, 'tablet01', '2026-03-13', 2, 'returned', '2026-05-13', '2026-03-31')");
        db.execSQL("INSERT INTO loans VALUES ('U04', 'Bayan', 'Maalouf', 'Trainee', '0966 12 011 2345', 'bayn.maaloof@cmail.com', 4, 'tablet02', '2026-03-14', 2, 'returned', '2026-05-14', '2026-04-02')");
        db.execSQL("INSERT INTO loans VALUES ('U05', 'Nadia', 'Nazari', 'Staff', '0966 16 011 2345', 'nadia.nazari@cmail.com', 5, 'phone03', '2026-03-19', 1, 'out', '2026-04-19', NULL)");
        db.execSQL("INSERT INTO loans VALUES ('U06', 'Saad', 'Mifsud', 'Trainee', '0966 58 013 2345', 'saad.mifsud@cmail.com', 6, 'tablet03', '2026-03-21', 1, 'returned', '2026-04-21', '2026-03-24')");
        db.execSQL("INSERT INTO loans VALUES ('U07', 'Betul', 'Dagher', 'Trainee', '0966 59 011 8133', 'betul.dagher@cmail.com', 7, 'tablet04', '2026-03-22', 1, 'out', '2026-04-22', NULL)");
        db.execSQL("INSERT INTO loans VALUES ('U08', 'Nura', 'Nassar', 'Staff', '0966 51 016 4289', 'nura.nassar@cmail.com', 8, 'phone04', '2026-04-04', 2, 'out', '2026-06-04', NULL)");
        db.execSQL("INSERT INTO loans VALUES ('U09', 'Abdul', 'Haddad', 'Staff', '0966 52 018 5513', 'abdul.haddad@cmail.com', 9, 'phone05', '2026-04-05', 1, 'out', '2026-05-05', NULL)");
        db.execSQL("INSERT INTO loans VALUES ('U10', 'Faizah', 'Basara', 'Staff', '0966 59 011 8253', 'faizah.basara@cmail.com', 10, 'phone06', '2026-04-12', 1, 'out', '2026-05-12', NULL)");
    }

    @Override
    public void onUpgrade(SQLiteDatabase db,
                          int oldVersion, int newVersion) {
        db.execSQL("DROP TABLE IF EXISTS loans");
        onCreate(db);
    }

    // Search for the equipment ID
    boolean deviceExists(String id) {
        Cursor cursor = getReadableDatabase().rawQuery(
                "SELECT equipment_id FROM loans WHERE equipment_id = ?",
                new String[]{id});

        boolean found = cursor.moveToFirst();
        cursor.close();
        return found;
    }

    // Insert a new borrowing record
    void signOut(String id, String name,
                 String borrowed, String due) {
        ContentValues values = new ContentValues();

        values.put("Firstname", name);
        values.put("equipment_id", id);
        values.put("date_borrowed", borrowed);
        values.put("length_of_loan_in_months", 2);
        values.put("status", "out");
        values.put("due_date", due);

        getWritableDatabase().insertOrThrow("loans", null, values);
    }
}


```
--------
activity_main.xml

```xml
<?xml version="1.0" encoding="utf-8"?>
<ScrollView xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:app="http://schemas.android.com/apk/res-auto"
    android:layout_width="match_parent"
    android:layout_height="match_parent"
    android:fitsSystemWindows="true">

    <LinearLayout
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:orientation="vertical"
        android:padding="20dp">

        <TextView
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:text="TrackMe"
            android:textColor="@color/turquoise"
            android:textSize="32sp"
            android:textStyle="bold" />

        <TextView
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginBottom="20dp"
            android:text="Equipment Borrowing System"
            android:textSize="14sp" />

        <LinearLayout
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:orientation="horizontal">

            <com.google.android.material.button.MaterialButton
                android:id="@+id/scanButton"
                android:layout_width="0dp"
                android:layout_height="60dp"
                android:layout_weight="1"
                android:layout_marginEnd="8dp"
                android:text="Scan QR"
                android:textSize="18sp"
                android:textStyle="bold"
                app:backgroundTint="@color/turquoise"
                app:cornerRadius="28dp" />

            <com.google.android.material.button.MaterialButton
                android:id="@+id/themeButton"
                android:layout_width="0dp"
                android:layout_height="60dp"
                android:layout_weight="1"
                android:layout_marginStart="8dp"
                android:text="Dark / Light"
                android:textSize="18sp"
                android:textStyle="bold"
                app:backgroundTint="@color/turquoise_secondary"
                app:cornerRadius="28dp" />

        </LinearLayout>

        <LinearLayout
            android:id="@+id/form"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="20dp"
            android:orientation="vertical"
            android:padding="16dp"
            android:visibility="gone">

            <TextView
                android:id="@+id/deviceText"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:textColor="@color/turquoise_dark"
                android:textSize="22sp"
                android:textStyle="bold" />

            <TextView
                android:id="@+id/dateText"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:layout_marginTop="6dp"
                android:textSize="18sp" />

            <EditText
                android:id="@+id/nameBox"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:layout_marginTop="16dp"
                android:hint="Write your name"
                android:inputType="textPersonName"
                android:padding="12dp"
                android:textSize="20sp" />

            <LinearLayout
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:layout_marginTop="16dp"
                android:orientation="horizontal">

                <com.google.android.material.button.MaterialButton
                    android:id="@+id/saveButton"
                    android:layout_width="0dp"
                    android:layout_height="56dp"
                    android:layout_weight="1"
                    android:layout_marginEnd="8dp"
                    android:text="Save Record"
                    android:textSize="18sp"
                    android:textStyle="bold"
                    app:backgroundTint="@color/turquoise"
                    app:cornerRadius="28dp" />

                <com.google.android.material.button.MaterialButton
                    android:id="@+id/queryButton"
                    android:layout_width="0dp"
                    android:layout_height="56dp"
                    android:layout_weight="1"
                    android:layout_marginStart="8dp"
                    android:text="View Queries"
                    android:textSize="18sp"
                    android:textStyle="bold"
                    app:backgroundTint="@color/turquoise_dark"
                    app:cornerRadius="28dp" />

            </LinearLayout>

        </LinearLayout>

        <TextView
            android:id="@+id/messageText"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="20dp"
            android:textSize="20sp" />

    </LinearLayout>
</ScrollView>


```
-----------
TableActivity.java

```java

package com.abccollege.trackme;


import android.database.Cursor; // Used to read query results from database
import android.os.Bundle; // Used to save and restore activity state
import android.widget.Button; // UI element for clickable buttons
import android.widget.EditText; // UI element for user text input
import android.widget.TextView; // UI element for displaying text
import androidx.appcompat.app.AppCompatActivity; // Base activity class for modern Android UI


// ---------- THE QUERIES PAGE ----------
public class TableActivity extends AppCompatActivity {


    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_table);


        // Query 1: Who had tablet01 on loan on 20 March
        showResult(R.id.result1,
                "SELECT Firstname FROM loans "
                        + "WHERE equipment_id = 'tablet01' "
                        + "AND date_borrowed <= '2026-03-20' "
                        + "AND (date_returned IS NULL OR date_returned > '2026-03-20')");


        // Query 2: What equipment is out on loan on 1 April
        showResult(R.id.result2,
                "SELECT DISTINCT equipment_id FROM loans "
                        + "WHERE date_borrowed <= '2026-04-01' "
                        + "AND (date_returned IS NULL OR date_returned > '2026-04-01')");


        // Query 3: Equipment, users and dates due for return in May
        showResult(R.id.result3,
                "SELECT equipment_id, Firstname, due_date FROM loans "
                        + "WHERE due_date LIKE '2026-05-%' "
                        + "ORDER BY due_date");


        // Query 4: Write a device name and press Enter to see its loans
        EditText deviceBox = findViewById(R.id.deviceBox);
        Button enterButton = findViewById(R.id.enterButton);


        enterButton.setOnClickListener(v -> {
            String device = deviceBox.getText().toString().trim();


            showResult(R.id.result4,
                    "SELECT Firstname, date_borrowed, status FROM loans "
                            + "WHERE equipment_id LIKE ?", device);
        });
    }


    // Run one query and write its result on the page
    // Each ? in the query is replaced by one of the values
    private void showResult(int textId, String sql, String... values) {
        DeviceDatabase database = new DeviceDatabase(this);
        Cursor cursor = database.getReadableDatabase().rawQuery(sql, values);


        String result = "";
        while (cursor.moveToNext()) {
            // One line for each row, like: tablet01, Noura, 2026-05-13
            String line = cursor.getString(0);
            for (int i = 1; i < cursor.getColumnCount(); i++) {
                line += ", " + cursor.getString(i);
            }
            result += line + "\n";
        }


        if (result.isEmpty()) {
            result = "No results";
        }


        TextView resultText = findViewById(textId);
        resultText.setText(result.trim());


        cursor.close();
        database.close();
    }
}

```
------
activity_table.xml

```xml

<?xml version="1.0" encoding="utf-8"?>
<ScrollView xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:app="http://schemas.android.com/apk/res-auto"
    android:layout_width="match_parent"
    android:layout_height="match_parent"
    android:fitsSystemWindows="true">

    <LinearLayout
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:orientation="vertical"
        android:padding="20dp">

        <TextView
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:text="Database Queries"
            android:textColor="@color/turquoise"
            android:textSize="28sp"
            android:textStyle="bold" />

        <!-- Query 1 -->
        <TextView
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="16dp"
            android:text="SELECT Firstname FROM loans WHERE equipment_id = 'tablet01' AND date_borrowed &lt;= '2026-03-20' AND (date_returned IS NULL OR date_returned &gt; '2026-03-20');"
            android:textSize="16sp"
            android:textStyle="bold" />

        <TextView
            android:id="@+id/result1"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="4dp"
            android:textColor="@color/turquoise_dark"
            android:textSize="16sp" />

        <!-- Query 2 -->
        <TextView
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="20dp"
            android:text="SELECT DISTINCT equipment_id FROM loans WHERE date_borrowed &lt;= '2026-04-01' AND (date_returned IS NULL OR date_returned &gt; '2026-04-01');"
            android:textSize="16sp"
            android:textStyle="bold" />

        <TextView
            android:id="@+id/result2"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="4dp"
            android:textColor="@color/turquoise_dark"
            android:textSize="16sp" />

        <!-- Query 3 -->
        <TextView
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="20dp"
            android:text="SELECT equipment_id, Firstname, due_date FROM loans WHERE due_date LIKE '2026-05-%' ORDER BY due_date;"
            android:textSize="16sp"
            android:textStyle="bold" />

        <TextView
            android:id="@+id/result3"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="4dp"
            android:textColor="@color/turquoise_dark"
            android:textSize="16sp" />

   !-- Query 4 -->
        <TextView
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="20dp"
            android:text="Search by device name"
            android:textSize="16sp"
            android:textStyle="bold" />

        <LinearLayout
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="8dp"
            android:orientation="horizontal">

            <EditText
                android:id="@+id/deviceBox"
                android:layout_width="0dp"
                android:layout_height="wrap_content"
                android:layout_weight="1"
                android:hint="Device name (e.g. tablet01)"
                android:inputType="text"
                android:padding="12dp"
                android:textSize="18sp" />

            <com.google.android.material.button.MaterialButton
                android:id="@+id/enterButton"
                android:layout_width="wrap_content"
                android:layout_height="52dp"
                android:layout_marginStart="8dp"
                android:text="Run"
                android:textSize="16sp"
                android:textStyle="bold"
                app:backgroundTint="@color/turquoise"
                app:cornerRadius="24dp" />

        </LinearLayout>

        <TextView
            android:id="@+id/result4"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="4dp"
            android:textColor="@color/turquoise_dark"
            android:textSize="16sp" />

    </LinearLayout>
</ScrollView>

```

-----
colors

```xml
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="black">#FF000000</color>
    <color name="white">#FFFFFFFF</color>
    <color name="turquoise">#009688</color>
    <color name="turquoise_dark">#00695C</color>
    <color name="turquoise_light">#E0F2F1</color>
    <color name="turquoise_secondary">#00796B</color>
    <color name="primary_color">#009688</color>
    <color name="primary_dark">#00695C</color>
    <color name="secondary_color">#00796B</color>
</resources>

```


![Image description](https://dev-to-uploads.s3.us-east-2.amazonaws.com/uploads/articles/wostobk2nzvut45g3a7z.png)

