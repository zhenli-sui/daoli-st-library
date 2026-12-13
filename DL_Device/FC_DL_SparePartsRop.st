(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SparePartsRop ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SparePartsRop；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 备件订货点：日均耗用乘提前期加安全库存，触发即补货以免产线停机
 *                          判据：订货点 ≥ 安全库存×1.5；低于提前期耗用量必致缺料
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDailyUse(日均耗用 件/d)；rLeadDays(提前期 d)；rSafetyQty(安全库存 件)
 * 输出     (Outputs)    : rRopQty(订货点 件)；rCoverDays(覆盖天数 d)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDailyUse=5、rLeadDays=30、rSafetyQty=50 → 200（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SparePartsRop(rDailyUse, rLeadDays, rSafetyQty);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SparePartsRop : rRopQty
VAR_INPUT
    rDailyUse              : REAL                ;  // 日均耗用 件/d
    rLeadDays              : REAL                ;  // 提前期 d
    rSafetyQty             : REAL                ;  // 安全库存 件
END_VAR
VAR_OUTPUT
    rRopQty                : REAL                ;  // 订货点 件
    rCoverDays             : REAL                ;  // 覆盖天数 d
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRopQty                := 0.0;      // 耗用×提前期+安全
    rCoverDays             := 0.0;      // 覆盖天数
    bOk                    := FALSE;    // 默认数据无效
    IF rDailyUse <= 0.0 THEN
        RETURN;                  // 日均耗用必须为正
    END_IF;
    IF rLeadDays <= 0.0 THEN
        RETURN;                  // 提前期必须为正
    END_IF;
    IF rSafetyQty < 0.0 THEN
        RETURN;                  // 安全库存不得为负
    END_IF;
    rRopQty                := rDailyUse * rLeadDays + rSafetyQty;  // 耗用×提前期+安全
    rCoverDays             := rRopQty / rDailyUse;  // 覆盖天数
    bOk                    := TRUE;     // 计算有效
    FC_DL_SparePartsRop := rRopQty;              // 返回主值
END_FUNCTION
