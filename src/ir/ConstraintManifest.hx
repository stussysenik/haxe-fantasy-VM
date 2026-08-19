/**
 * ConstraintManifest.hx — The register the creator sets.
 *
 * Sealed composition: a manifest is built only from the closed vocabulary.
 * A cartridge may only express designs inside its manifest.
 */
package ir;

enum TypeScale {
  Compact;
  Standard;
  Large;
}

typedef ConstraintManifest = {
  paletteName:String,
  palette:Array<Int>,
  typeScale:TypeScale,
  spacingStep:Int,
}