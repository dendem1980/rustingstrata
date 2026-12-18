--- src/vulkan/mod.rs.orig	2026-11-28 00:00:00 UTC
+++ src/vulkan/mod.rs
@@ -1214,13 +1214,18 @@
     /// Free from `VK_EXT_memory_budget` when the driver has it, else the heap size less this backend's buffers.
     fn mem_info(&self) -> anyhow::Result<(usize, usize)> {
         let m = &self.0.mem;
-        let h = (0..m.memory_heap_count as usize).find(|&h| m.memory_heaps[h].flags.contains(vk::MemoryHeapFlags::DEVICE_LOCAL))
-            .context("no device-local heap")?;
-        let total = m.memory_heaps[h].size as usize;
+        let heaps: Vec<usize> = (0..m.memory_heap_count as usize)
+            .filter(|&h| m.memory_heaps[h].flags.contains(vk::MemoryHeapFlags::DEVICE_LOCAL))
+            .collect();
+        ensure!(!heaps.is_empty(), "no device-local heap");
+        let total: usize = heaps.iter().map(|&h| m.memory_heaps[h].size as usize).sum();
         if !self.0.budget { return Ok((total.saturating_sub(self.0.st().bufs.values().map(|b| b.1).sum()), total)); }
         let mut b = vk::PhysicalDeviceMemoryBudgetPropertiesEXT::default();
         let mut p = vk::PhysicalDeviceMemoryProperties2::default().push_next(&mut b);
         unsafe { self.0.instance.get_physical_device_memory_properties2(self.0.pd, &mut p) };
         let _ = p;
-        Ok((b.heap_budget[h].saturating_sub(b.heap_usage[h]) as usize, total))
+        let free: usize = heaps.iter()
+            .map(|&h| b.heap_budget[h].saturating_sub(b.heap_usage[h]) as usize)
+            .sum();
+        Ok((free, total))
     }
 
     fn sync(&self) -> anyhow::Result<()> { self.0.flush(&mut self.0.st()) }
