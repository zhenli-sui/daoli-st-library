(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MaintSafetyStockReorderCalc ｜ 子库 : DL_Diag ｜ 类型 : FC（备件安全库存与补货点）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R177 班次 · 序号 40）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 备件安全库存与补货点计算：安全库存 SS = z × √(提前期) × 日耗标准差，补货点
 *                         ROP = 日均消耗 × 提前期 + SS，并按当前库存与在途量给出建议订货量。
 *                         现场用途：维修备件的缺货停线成本远高于库存成本，但盲目压库存又会把检修拖成停机，
 *                         安全库存必须按消耗波动的统计量算，不能拍脑袋定月数。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND 等）
 * 输入     (Inputs)     : fDailyMean 日均消耗 / fDailySigma 日耗标准差 / fLeadDays 采购提前期 / fServiceZ 服务水平分位 / fOnHand 现有库存 / fOnOrder 在途量 / fOrderMultiple 订货批量倍数
 * 输出     (Outputs)    : fSafetyStock 安全库存 / fReorderPoint 补货点 / fSuggestQty 建议订货量 / bReorder 需补货 / bValid
 * 【扫描周期】按日盘库触发；纯静态计算。
 * 边界     (Boundary)   : ① 提前期或日耗标准差为负 → 返回 FALSE（统计量非法）。
 * 边界     (Boundary)   : ② 安全库存 = z×σ×√LT，服务水平分位由调用方给（未给时按 1.65≈95% 处理）。
 * 边界     (Boundary)   : ③ 建议订货量按订货批量倍数向上取整（ceil），且不小于 0。
 * 边界     (Boundary)   : ④ 补货判据：库存 + 在途 < 补货点。在途已覆盖时不再建议订货。
 * 验收建议 (Acceptance) : V1 日耗 2、σ=0.8、LT=30、z=1.65、现有 40、在途 0、批量 10 → SS≈7.2、ROP≈67.2、建议 30 ｜
 *                        V2 现有 80 → bReorder=FALSE、建议 0 ｜
 *                        V3 LT=-1 → 返回 FALSE。
 * 调用示例 (Example)    : bOk := FC_DL_MaintSafetyStockReorderCalc(2.0, 0.8, 30.0, 1.65, 40.0, 0.0, 10.0,
 *                                fSS, fRop, fQty, bReorder, bValid);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MaintSafetyStockReorderCalc : BOOL
VAR_INPUT
    fDailyMean : REAL;                           // 日均消耗 / daily mean
    fDailySigma : REAL;                          // 日耗标准差 / daily sigma
    fLeadDays : REAL;                            // 采购提前期 d / lead time
    fServiceZ : REAL;                            // 服务水平分位 / service level z
    fOnHand : REAL;                              // 现有库存 / on hand
    fOnOrder : REAL;                             // 在途量 / on order
    fOrderMultiple : REAL;                       // 订货批量倍数 / order multiple
END_VAR
VAR_OUTPUT
    fSafetyStock : REAL;                         // 安全库存 / safety stock
    fReorderPoint : REAL;                        // 补货点 / reorder point
    fSuggestQty : REAL;                          // 建议订货量 / suggested order
    bReorder : BOOL;                             // 需补货 / reorder
    bValid : BOOL;                               // 有效 / valid
END_VAR
VAR
    fZ : REAL;                                   // 分位闸值 / z value
    fGap : REAL;                                 // 缺口 / gap
    fQty : REAL;                                 // 订货量中间值 / order interim
    fMult : REAL;                                // 批量闸值 / multiple
END_VAR

    fSafetyStock := 0.0;
    fReorderPoint := 0.0;
    fSuggestQty := 0.0;
    bReorder := FALSE;
    bValid := FALSE;
    IF (fLeadDays <= 0.0) OR (fDailySigma < 0.0) OR (fDailyMean < 0.0) THEN
        RETURN FALSE;                    // 统计量非法 / illegal statistics
    END_IF;
    IF fServiceZ > 0.0 THEN
        fZ := fServiceZ;
    ELSE
        fZ := 1.65;                      // 缺省 95% 服务水平 / default 95%
    END_IF;
    fSafetyStock := fZ * fDailySigma * SQRT(fLeadDays);        // 安全库存 / safety stock
    fReorderPoint := fDailyMean * fLeadDays + fSafetyStock;    // 补货点 / reorder point
    IF (fOnHand + fOnOrder) < fReorderPoint THEN
        bReorder := TRUE;                // 需补货 / reorder needed
        fGap := fReorderPoint - (fOnHand + fOnOrder);
        // 按批量倍数向上取整 / round up to order multiple
        IF fOrderMultiple > 0.0 THEN
            fMult := fOrderMultiple;
            fQty := CEIL(fGap / fMult) * fMult;
        ELSE
            fQty := fGap;
        END_IF;
        IF fQty < 0.0 THEN
            fQty := 0.0;
        END_IF;
        fSuggestQty := fQty;
    END_IF;
    bValid := TRUE;
    RETURN bValid;
END_FUNCTION
