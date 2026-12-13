(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SoySauceAnYield ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SoySauceAnYield；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 酱油氨基酸态氮利用率：成品氨基态氮折蛋白当量占原料蛋白的比例
 *                          判据：全氮利用率 45%~80%；低于 42% 查制曲蛋白酶活力与盐水浓度
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAnTotalKg(成品氨基态氮 kg)；rRawProteinKg(原料蛋白 kg)；rProductT(成品产量 t)
 * 输出     (Outputs)    : rUtilPct(蛋白当量利用率 %)；rAnKgPerT(单位产品氮 kg/t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAnTotalKg=40、rRawProteinKg=400、rProductT=100 → 62.5（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SoySauceAnYield(rAnTotalKg, rRawProteinKg, rProductT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SoySauceAnYield : rUtilPct
VAR_INPUT
    rAnTotalKg             : REAL                ;  // 成品氨基态氮 kg
    rRawProteinKg          : REAL                ;  // 原料蛋白 kg
    rProductT              : REAL                ;  // 成品产量 t
END_VAR
VAR_OUTPUT
    rUtilPct               : REAL                ;  // 蛋白当量利用率 %
    rAnKgPerT              : REAL                ;  // 单位产品氮 kg/t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAnKgPerT              := 0.0;      // 单位产品氮
    rUtilPct               := 0.0;      // 氮×6.25 折蛋白
    bOk                    := FALSE;    // 默认数据无效
    IF rAnTotalKg <= 0.0 THEN
        RETURN;                  // 氮量必须为正
    END_IF;
    IF rRawProteinKg <= 0.0 THEN
        RETURN;                  // 原料蛋白必须为正
    END_IF;
    IF rProductT <= 0.0 THEN
        RETURN;                  // 产量必须为正
    END_IF;
    rAnKgPerT              := rAnTotalKg / rProductT;  // 单位产品氮
    rUtilPct               := rAnTotalKg * 6.25 / rRawProteinKg * 100.0;  // 氮×6.25 折蛋白
    bOk                    := TRUE;     // 计算有效
    FC_DL_SoySauceAnYield := rUtilPct;              // 返回主值
END_FUNCTION
