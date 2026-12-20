"""Convertit un fichier STEP (assemblage FreeCAD) en glTF binaire (.glb).

Conserve la hiérarchie, les noms et les couleurs de l'assemblage (via XCAF),
convertit les millimètres en mètres (unité de Godot).

Usage : python step2glb.py entree.step sortie.glb [--deflection 0.1] [--angle 0.5]
"""
import argparse
import sys
import time

from OCP.BRepMesh import BRepMesh_IncrementalMesh
from OCP.IFSelect import IFSelect_RetDone
from OCP.Message import Message_ProgressRange
from OCP.RWGltf import RWGltf_CafWriter, RWGltf_WriterTrsfFormat
from OCP.RWMesh import RWMesh_CoordinateSystem
from OCP.STEPCAFControl import STEPCAFControl_Reader
from OCP.collections import IndexedDataMap_TCollection_AsciiString_TCollection_AsciiString as FileInfo
from OCP.TCollection import TCollection_AsciiString, TCollection_ExtendedString
from OCP.collections import Sequence_TDF_Label as TDF_LabelSequence
from OCP.TDocStd import TDocStd_Document
from OCP.XCAFDoc import XCAFDoc_DocumentTool


def convert(src, dst, deflection, angle):
    t0 = time.time()
    doc = TDocStd_Document(TCollection_ExtendedString("XmlXCAF"))
    reader = STEPCAFControl_Reader()
    reader.SetColorMode(True)
    reader.SetNameMode(True)
    reader.SetLayerMode(False)
    if reader.ReadFile(src) != IFSelect_RetDone:
        sys.exit(f"Lecture STEP impossible : {src}")
    if not reader.Transfer(doc):
        sys.exit(f"Transfert STEP -> XCAF impossible : {src}")
    t1 = time.time()

    # Maillage de chaque forme libre (les instances partagent le maillage).
    shape_tool = XCAFDoc_DocumentTool.ShapeTool_s(doc.Main())
    labels = TDF_LabelSequence()
    shape_tool.GetFreeShapes(labels)
    for i in range(1, labels.Length() + 1):
        shape = shape_tool.GetShape_s(labels.Value(i))
        # deflection en mm (unité du STEP), relative=False
        BRepMesh_IncrementalMesh(shape, deflection, False, angle, True)
    t2 = time.time()

    writer = RWGltf_CafWriter(TCollection_AsciiString(dst), True)  # True = binaire
    conv = writer.ChangeCoordinateSystemConverter()
    conv.SetInputLengthUnit(0.001)  # mm -> m
    conv.SetInputCoordinateSystem(RWMesh_CoordinateSystem.RWMesh_CoordinateSystem_Zup)
    conv.SetOutputCoordinateSystem(RWMesh_CoordinateSystem.RWMesh_CoordinateSystem_glTF)
    writer.SetTransformationFormat(RWGltf_WriterTrsfFormat.RWGltf_WriterTrsfFormat_TRS)
    writer.SetMergeFaces(True)  # une primitive par pièce : bien moins de draw calls
    if not writer.Perform(doc, FileInfo(), Message_ProgressRange()):
        sys.exit(f"Écriture glTF impossible : {dst}")
    t3 = time.time()
    print(f"{src} -> {dst} | lecture {t1-t0:.1f}s, maillage {t2-t1:.1f}s, écriture {t3-t2:.1f}s")


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("src")
    p.add_argument("dst")
    p.add_argument("--deflection", type=float, default=0.1, help="écart de corde max en mm")
    p.add_argument("--angle", type=float, default=0.5, help="écart angulaire max en radians")
    a = p.parse_args()
    convert(a.src, a.dst, a.deflection, a.angle)
