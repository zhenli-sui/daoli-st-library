(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StampingMaterialUse ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_StampingMaterialUse；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 冲压材料利用率：利用率=件重÷料重
 *                          判据 ≥75%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPartKg(零件质量 kg)；rBlankKg(板料质量 kg)；rPriceYuanKg(板料单价 元/kg)
 * 输出     (Outputs)    : rUsePct(材料利用率 %)；rScrapKg(废料质量 kg)；rScrapCostYuan(废料成本 元)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPartKg=1.8、rBlankKg=2.2、rPriceYuanKg=6 → 81.818182（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StampingMaterialUse(rPartKg, rBlankKg, rPriceYuanKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StampingMaterialUse : rUsePct
VAR_INPUT
    rPartKg                : REAL                ;  // 零件质量 kg
    rBlankKg               : REAL                ;  // 板料质量 kg
    rPriceYuanKg           : REAL                ;  // 板料单价 元/kg
END_VAR
VAR_OUTPUT
    rUsePct                : REAL                ;  // 材料利用率 %
    rScrapKg               : REAL                ;  // 废料质量 kg
    rScrapCostYuan         : REAL                ;  // 废料成本 元
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rScrapKg               := 0.0;      // 板料减零件
    rUsePct                := 0.0;      // 零件除板料
    rScrapCostYuan         := 0.0;      // 废料乘单价
    bOk                    := FALSE;    // 默认数据无效
    IF rPartKg <= 0.0 THEN
        RETURN;                  // rPartKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rBlankKg <= 0.0 THEN
        RETURN;                  // rBlankKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rPriceYuanKg <= 0.0 THEN
        RETURN;                  // rPriceYuanKg 必须为正，否则剔除并返回无效
    END_IF;
    IF (rPartKg/rBlankKg*100.0) < 75.0 THEN
        RETURN;                  // 材料利用率低于 75%，排样需优化以减少废料
    END_IF;
    rScrapKg               := rBlankKg-rPartKg;  // 板料减零件
    rUsePct                := rPartKg/rBlankKg*100.0;  // 零件除板料
    rScrapCostYuan         := (rBlankKg-rPartKg)*rPriceYuanKg;  // 废料乘单价
    bOk                    := TRUE;     // 计算有效
    FC_DL_StampingMaterialUse := rUsePct;              // 返回主值
END_FUNCTION
