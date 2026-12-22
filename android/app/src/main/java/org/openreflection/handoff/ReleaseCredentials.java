// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import android.content.SharedPreferences;
import android.security.keystore.KeyGenParameterSpec;
import android.security.keystore.KeyProperties;
import android.util.Base64;
import java.nio.charset.StandardCharsets;
import java.security.KeyStore;
import javax.crypto.Cipher;
import javax.crypto.KeyGenerator;
import javax.crypto.SecretKey;
import javax.crypto.spec.GCMParameterSpec;

/** Encrypt the optional read-only GitHub credential using Android's non-exportable app key. */
final class ReleaseCredentials {
    private static final String ALIAS="openreflection_release_credential";
    private static final String FIELD="encryptedCredential";
    private final SharedPreferences prefs;
    ReleaseCredentials(SharedPreferences prefs){this.prefs=prefs;}
    boolean exists(){return prefs.contains(FIELD);}
    private SecretKey key(boolean create)throws Exception{
        KeyStore store=KeyStore.getInstance("AndroidKeyStore");
        store.load(null);
        if(store.containsAlias(ALIAS))return (SecretKey)store.getKey(ALIAS,null);
        if(!create)throw new IllegalStateException("Missing credential key");
        KeyGenerator gen=KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES,"AndroidKeyStore");
        gen.init(new KeyGenParameterSpec.Builder(ALIAS,KeyProperties.PURPOSE_ENCRYPT|KeyProperties.PURPOSE_DECRYPT)
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setKeySize(256).build());
        return gen.generateKey();
    }
    void save(String value)throws Exception{
        if(!UpdatePolicy.validCredential(value))throw new IllegalArgumentException("Invalid credential");
        Cipher cipher=Cipher.getInstance("AES/GCM/NoPadding");
        cipher.init(Cipher.ENCRYPT_MODE,key(true));
        String encrypted=Base64.encodeToString(cipher.getIV(),Base64.NO_WRAP)+":"+
            Base64.encodeToString(cipher.doFinal(value.getBytes(StandardCharsets.UTF_8)),Base64.NO_WRAP);
        if(!prefs.edit().putString(FIELD,encrypted).commit())throw new IllegalStateException("Could not save credential");
    }
    String read()throws Exception{
        String stored=prefs.getString(FIELD,null);
        if(stored==null)return null;
        String[] parts=stored.split(":",-1);
        if(parts.length!=2)throw new IllegalStateException("Invalid encrypted credential");
        Cipher cipher=Cipher.getInstance("AES/GCM/NoPadding");
        cipher.init(Cipher.DECRYPT_MODE,key(false),new GCMParameterSpec(128,Base64.decode(parts[0],Base64.NO_WRAP)));
        String value=new String(cipher.doFinal(Base64.decode(parts[1],Base64.NO_WRAP)),StandardCharsets.UTF_8);
        if(!UpdatePolicy.validCredential(value))throw new IllegalStateException("Invalid decrypted credential");
        return value;
    }
    void clear(){
        if(!prefs.edit().remove(FIELD).commit())throw new IllegalStateException("Could not remove credential");
    }
}
