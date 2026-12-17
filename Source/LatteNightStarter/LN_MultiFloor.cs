using System;
using System.Collections.Generic;
using RimWorld;
using RimWorld.Planet;
using UnityEngine;
using Verse;

namespace LatteNightStarter
{
    /// <summary>
    /// Real multi-storey support for RimWorld 1.7.
    ///
    /// Every storey above the ground is a real pocket map stored inside the
    /// save. A staircase remembers the chain id and its storey index. The map
    /// component on each pocket map stores the same pair, so storeys can be
    /// found after loading a save without relying on file names.
    /// </summary>
    public class Building_LN_Stairs : Building
    {
        public string chainId = "";
        public int level;

        public int StoreyNumber => level + 1;

        public override void ExposeData()
        {
            base.ExposeData();
            Scribe_Values.Look(ref chainId, "LN_chainId", "");
            Scribe_Values.Look(ref level, "LN_level", 0);
        }

        public override void SpawnSetup(Map map, bool respawningAfterLoad)
        {
            base.SpawnSetup(map, respawningAfterLoad);
            if (!chainId.NullOrEmpty())
            {
                return;
            }

            LN_MultiFloorMapComponent component = map.GetComponent<LN_MultiFloorMapComponent>();
            if (component != null && !component.chainId.NullOrEmpty())
            {
                // A staircase built on an upper storey joins that storey's
                // chain. It belongs to the same level as the map it stands on.
                chainId = component.chainId;
                level = component.level;
            }
            else
            {
                chainId = LN_MultiFloor.NewChainId();
                level = 0;
            }
        }

        public override IEnumerable<Gizmo> GetGizmos()
        {
            foreach (Gizmo gizmo in base.GetGizmos())
            {
                yield return gizmo;
            }

            bool hasTravellers = LN_MultiFloor.HasTravellersNear(this);

            Command_Action up = new Command_Action
            {
                defaultLabel = "LN_StairsGoUp".Translate(),
                defaultDesc = "LN_StairsGoUpDesc".Translate(),
                icon = ContentFinder<Texture2D>.Get("UI/Commands/LN_StairsUp"),
                action = delegate { LN_MultiFloor.TryTravel(this, 1); }
            };
            if (!hasTravellers)
            {
                up.Disabled = true;
                up.disabledReason = "LN_StairsNoPawnsNearby".Translate();
            }
            yield return up;

            if (level > 0)
            {
                Command_Action down = new Command_Action
                {
                    defaultLabel = "LN_StairsGoDown".Translate(),
                    defaultDesc = "LN_StairsGoDownDesc".Translate(),
                    icon = ContentFinder<Texture2D>.Get("UI/Commands/LN_StairsDown"),
                    action = delegate { LN_MultiFloor.TryTravel(this, -1); }
                };
                if (!hasTravellers)
                {
                    down.Disabled = true;
                    down.disabledReason = "LN_StairsNoPawnsNearby".Translate();
                }
                else if (!LN_MultiFloor.HasLowerStorey(Map))
                {
                    down.Disabled = true;
                    down.disabledReason = "LN_StairsLowerFloorMissing".Translate();
                }
                yield return down;
            }
        }

        public override string GetInspectString()
        {
            string text = base.GetInspectString();
            string line = "LN_StairsInspectFloor".Translate(StoreyNumber);
            if (text.NullOrEmpty())
            {
                return line;
            }
            return text + "\n" + line;
        }
    }

    /// <summary>
    /// Marks a pocket map as a storey and stores its identity. Ground maps
    /// have an empty chain id, so they are never mistaken for a storey.
    /// </summary>
    public class LN_MultiFloorMapComponent : MapComponent
    {
        public string chainId = "";
        public int level;

        public LN_MultiFloorMapComponent(Map map) : base(map)
        {
        }

        public override void ExposeData()
        {
            base.ExposeData();
            Scribe_Values.Look(ref chainId, "LN_chainId", "");
            Scribe_Values.Look(ref level, "LN_level", 0);
        }
    }

    /// <summary>
    /// The single gen step of LN_StoreyMapGenerator. All actual copying is done
    /// in extraInitBeforeContentGen, before regions and rooms are built.
    /// </summary>
    public class GenStep_LN_Empty : GenStep
    {
        public override int SeedPart => 0;

        public override void Generate(Map map, GenStepParams parms)
        {
            // Intentionally empty.
        }
    }

    public static class LN_MultiFloor
    {
        public const float TravelRadius = 8f;
        private const string StoreyGeneratorDefName = "LN_StoreyMapGenerator";
        private const string StairsDefName = "LN_Stairs";

        private static System.Random random = new System.Random();

        public static string NewChainId()
        {
            return "ln_" + DateTime.UtcNow.Ticks.ToString("x") + "_" + random.Next(0x1000000).ToString("x6");
        }

        public static bool HasTravellersNear(Building_LN_Stairs stairs)
        {
            return TravellersNear(stairs).Count > 0;
        }

        public static List<Pawn> TravellersNear(Building_LN_Stairs stairs)
        {
            List<Pawn> result = new List<Pawn>();
            if (stairs == null || stairs.Map == null || !stairs.Spawned)
            {
                return result;
            }

            IReadOnlyList<Pawn> spawned = stairs.Map.mapPawns.AllPawnsSpawned;
            for (int i = 0; i < spawned.Count; i++)
            {
                Pawn pawn = spawned[i];
                if (pawn == null || pawn.Destroyed || !pawn.IsFreeColonist)
                {
                    continue;
                }
                if (!pawn.Position.InHorDistOf(stairs.Position, TravelRadius))
                {
                    continue;
                }
                result.Add(pawn);
            }
            return result;
        }

        /// <summary>
        /// The map directly below this one. PocketMapParent.sourceMap is scribed
        /// with the world, so this link survives save/load.
        /// </summary>
        public static bool HasLowerStorey(Map current)
        {
            return LowerStorey(current) != null;
        }

        public static Map LowerStorey(Map current)
        {
            if (current == null || current.IsPocketMap == false)
            {
                return null;
            }
            PocketMapParent parent = current.Parent as PocketMapParent;
            if (parent == null || parent.sourceMap == null)
            {
                return null;
            }
            LN_MultiFloorMapComponent sourceComponent = parent.sourceMap.GetComponent<LN_MultiFloorMapComponent>();
            LN_MultiFloorMapComponent currentComponent = current.GetComponent<LN_MultiFloorMapComponent>();
            if (currentComponent == null || sourceComponent == null)
            {
                return null;
            }
            if (sourceComponent.level != currentComponent.level - 1)
            {
                return null;
            }
            return parent.sourceMap;
        }

        public static bool TryFindStorey(string chainId, int level, out Map map)
        {
            map = null;
            if (chainId.NullOrEmpty() || level < 0)
            {
                return false;
            }
            for (int i = 0; i < Find.Maps.Count; i++)
            {
                Map candidate = Find.Maps[i];
                LN_MultiFloorMapComponent component = candidate.GetComponent<LN_MultiFloorMapComponent>();
                if (component != null && component.level == level && component.chainId == chainId)
                {
                    map = candidate;
                    return true;
                }
            }
            return false;
        }

        public static void TryTravel(Building_LN_Stairs stairs, int direction)
        {
            if (stairs == null || stairs.Destroyed || stairs.Map == null || direction == 0)
            {
                return;
            }

            try
            {
                Travel(stairs, direction);
            }
            catch (Exception exception)
            {
                Log.Error("[LN] Storey travel failed: " + exception);
                Messages.Message("LN_StairsTravelFailed".Translate(), MessageTypeDefOf.NegativeEvent);
            }
        }

        private static void Travel(Building_LN_Stairs stairs, int direction)
        {
            Map sourceMap = stairs.Map;
            string chainId = stairs.chainId;
            int sourceLevel = stairs.level;

            if (chainId.NullOrEmpty())
            {
                stairs.SpawnSetup(sourceMap, false);
                chainId = stairs.chainId;
                sourceLevel = stairs.level;
            }

            int targetLevel = sourceLevel + direction;
            if (targetLevel < 0)
            {
                return;
            }

            Map targetMap;
            if (direction < 0)
            {
                targetMap = LowerStorey(sourceMap);
                if (targetMap == null)
                {
                    Messages.Message("LN_StairsLowerFloorMissing".Translate(), MessageTypeDefOf.RejectInput);
                    return;
                }
            }
            else if (!TryFindStorey(chainId, targetLevel, out targetMap))
            {
                Messages.Message("LN_StairsCreatingStorey".Translate(targetLevel + 1), MessageTypeDefOf.NeutralEvent);
                targetMap = CreateStorey(stairs, chainId, targetLevel);
                if (targetMap == null)
                {
                    Messages.Message("LN_StairsTravelFailed".Translate(), MessageTypeDefOf.NegativeEvent);
                    return;
                }
            }

            List<Pawn> travellers = TravellersNear(stairs);
            if (travellers.Count == 0)
            {
                Messages.Message("LN_StairsNoPawnsNearby".Translate(), MessageTypeDefOf.RejectInput);
                return;
            }

            IntVec3 arrival = stairs.Position;
            int moved = 0;
            for (int i = 0; i < travellers.Count; i++)
            {
                Pawn pawn = travellers[i];
                if (pawn == null || pawn.Destroyed || !pawn.Spawned || pawn.Map != sourceMap)
                {
                    continue;
                }
                try
                {
                    IntVec3 cell = CellFinder.RandomClosewalkCellNear(arrival, targetMap, 8);
                    SkipUtility.SkipTo(pawn, cell, targetMap);
                    moved++;
                }
                catch (Exception exception)
                {
                    Log.Error("[LN] Could not move " + pawn + " to storey " + (targetLevel + 1) + ": " + exception);
                }
            }

            if (moved == 0)
            {
                Messages.Message("LN_StairsTravelFailed".Translate(), MessageTypeDefOf.NegativeEvent);
                return;
            }

            CameraJumper.TryJump(arrival, targetMap);
            Messages.Message("LN_FloorArrived".Translate(targetLevel + 1), MessageTypeDefOf.NeutralEvent);
            Log.Message("[LN] Moved " + moved + " colonist(s) to storey " + (targetLevel + 1) + " of chain " + chainId + ".");
        }

        private static Map CreateStorey(Building_LN_Stairs stairs, string chainId, int targetLevel)
        {
            Map sourceMap = stairs.Map;
            IntVec3 stairsCell = stairs.Position;
            MapGeneratorDef generatorDef = DefDatabase<MapGeneratorDef>.GetNamedSilentFail(StoreyGeneratorDefName);
            if (generatorDef == null)
            {
                Log.Error("[LN] MapGeneratorDef " + StoreyGeneratorDefName + " was not found.");
                return null;
            }

            PocketMapParent parent = WorldObjectMaker.MakeWorldObject(WorldObjectDefOf.PocketMap) as PocketMapParent;
            if (parent == null)
            {
                Log.Error("[LN] Could not create a PocketMapParent.");
                return null;
            }

            parent.sourceMap = sourceMap;
            parent.mapGenerator = generatorDef;

            Map targetMap = null;
            try
            {
                targetMap = MapGenerator.GenerateMap(
                    sourceMap.Size,
                    parent,
                    generatorDef,
                    null,
                    delegate(Map map) { CopyStorey(sourceMap, map, stairsCell, chainId, targetLevel); },
                    isPocketMap: true);
            }
            catch (Exception exception)
            {
                Log.Error("[LN] Storey generation failed: " + exception);
                if (targetMap != null && Find.Maps.Contains(targetMap))
                {
                    try
                    {
                        Current.Game.DeinitAndRemoveMap(targetMap, false);
                    }
                    catch (Exception cleanupException)
                    {
                        Log.Error("[LN] Could not clean up a failed storey map: " + cleanupException);
                    }
                }
                return null;
            }

            Find.World.pocketMaps.Add(parent);
            return targetMap;
        }

        private static void CopyStorey(Map sourceMap, Map targetMap, IntVec3 stairsCell, string chainId, int targetLevel)
        {
            LN_MultiFloorMapComponent component = targetMap.GetComponent<LN_MultiFloorMapComponent>();
            if (component != null)
            {
                component.chainId = chainId;
                component.level = targetLevel;
            }

            CopyTerrainAndRoofs(sourceMap, targetMap);
            CopyStructure(sourceMap, targetMap);
            SpawnStairs(targetMap, stairsCell, chainId, targetLevel);
        }

        private static void CopyTerrainAndRoofs(Map sourceMap, Map targetMap)
        {
            for (int z = 0; z < sourceMap.Size.z; z++)
            {
                for (int x = 0; x < sourceMap.Size.x; x++)
                {
                    IntVec3 cell = new IntVec3(x, 0, z);
                    int index = sourceMap.cellIndices.CellToIndex(cell);

                    TerrainDef top = sourceMap.terrainGrid.topGrid[index];
                    TerrainDef foundation = sourceMap.terrainGrid.foundationGrid[index];
                    TerrainDef under = sourceMap.terrainGrid.UnderTerrainAt(index);
                    ColorDef color = sourceMap.terrainGrid.colorGrid[index];

                    try
                    {
                        // Foundation first: SetFoundation refuses cells that
                        // already have an under-terrain. SetUnderTerrain does
                        // not perform that check, so a bridge over water can
                        // be rebuilt in this order.
                        if (foundation != null)
                        {
                            targetMap.terrainGrid.SetFoundation(cell, foundation);
                        }
                        if (under != null)
                        {
                            targetMap.terrainGrid.SetUnderTerrain(cell, under);
                        }
                        if (top != null && !top.isFoundation)
                        {
                            targetMap.terrainGrid.SetTerrain(cell, top);
                        }
                        if (color != null)
                        {
                            targetMap.terrainGrid.SetTerrainColor(cell, color);
                        }

                        RoofDef roof = sourceMap.roofGrid.RoofAt(cell);
                        if (roof != null)
                        {
                            targetMap.roofGrid.SetRoof(cell, roof);
                        }
                    }
                    catch (Exception exception)
                    {
                        Log.Warning("[LN] Could not copy terrain at " + cell + ": " + exception.Message);
                    }
                }
            }
        }

        private static void CopyStructure(Map sourceMap, Map targetMap)
        {
            List<Thing> structures = new List<Thing>();
            List<Thing> allThings = sourceMap.listerThings.AllThings;
            for (int i = 0; i < allThings.Count; i++)
            {
                Thing thing = allThings[i];
                if (thing == null || thing.Destroyed || !thing.Spawned)
                {
                    continue;
                }
                if (ShouldCopyStructure(thing))
                {
                    structures.Add(thing);
                }
            }

            int copied = 0;
            for (int i = 0; i < structures.Count; i++)
            {
                Thing source = structures[i];
                try
                {
                    Thing made = ThingMaker.MakeThing(source.def, source.Stuff);
                    if (source.def.useHitPoints)
                    {
                        made.HitPoints = source.HitPoints;
                    }
                    GenSpawn.Spawn(made, source.Position, targetMap, source.Rotation);
                    copied++;
                }
                catch (Exception exception)
                {
                    Log.Warning("[LN] Could not copy " + source + ": " + exception.Message);
                }
            }
            Log.Message("[LN] Copied " + copied + " wall/door structure(s) to the new storey.");
        }

        private static bool ShouldCopyStructure(Thing thing)
        {
            if (thing is Building_Door)
            {
                return true;
            }
            if (thing.def == null)
            {
                return false;
            }
            if (thing.def.IsWall)
            {
                return true;
            }
            if (thing.def.holdsRoof)
            {
                return true;
            }
            return thing.def.building != null && thing.def.building.isNaturalRock;
        }

        private static void SpawnStairs(Map map, IntVec3 cell, string chainId, int level)
        {
            if (!cell.InBounds(map))
            {
                Log.Error("[LN] Stairs cell " + cell + " is outside the new storey map.");
                return;
            }

            ThingDef stairsDef = DefDatabase<ThingDef>.GetNamedSilentFail(StairsDefName);
            if (stairsDef == null)
            {
                Log.Error("[LN] ThingDef " + StairsDefName + " was not found.");
                return;
            }

            Building_LN_Stairs stairs = ThingMaker.MakeThing(stairsDef) as Building_LN_Stairs;
            if (stairs == null)
            {
                Log.Error("[LN] " + StairsDefName + " does not use Building_LN_Stairs.");
                return;
            }

            stairs.chainId = chainId;
            stairs.level = level;
            GenSpawn.Spawn(stairs, cell, map, Rot4.North);
        }
    }
}
