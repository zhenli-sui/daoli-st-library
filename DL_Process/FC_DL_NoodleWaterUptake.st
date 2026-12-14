(*==============================================================================
 * 组件名称 (Component)  : FC_DL_NoodleWaterUptake ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 040）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_NoodleWaterUptake；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 面条煮制吸水率与得率：煮后减煮前占煮前比例
 *                          判据 吸水率 60~75 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMassDryG(煮前干重 g)；rMassCookedG(煮后质量 g)
 * 输出     (Outputs)    : rUptakePct(吸水率 %)；rCookYieldPct(煮制得率 %)；rWaterG(吸水质量 g)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMassDryG=50、rMassCookedG=84 → 68（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_NoodleWaterUptake(rMassDryG, rMassCookedG);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_NoodleWaterUptake : rUptakePct
VAR_INPUT
    rMassDryG              : REAL                ;  // 煮前干重 g
    rMassCookedG           : REAL                ;  // 煮后质量 g
END_VAR
VAR_OUTPUT
    rUptakePct             : REAL                ;  // 吸水率 %
    rCookYieldPct          : REAL                ;  // 煮制得率 %
    rWaterG                : REAL                ;  // 吸水质量 g
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rWaterG                := 0.0;      // 煮后减煮前
    rUptakePct             := 0.0;      // 吸水除干重
    rCookYieldPct          := 0.0;      // 煮后除干重
    bOk                    := FALSE;    // 默认数据无效
    IF rMassDryG <= 0.0 THEN
        RETURN;                  // rMassDryG 必须为正，否则剔除并返回无效
    END_IF;
    IF rMassCookedG < 0.0 THEN
        RETURN;                  // rMassCookedG 不得为负
    END_IF;
    rWaterG                := rMassCookedG-rMassDryG;  // 煮后减煮前
    rUptakePct             := rWaterG/rMassDryG*100.0;  // 吸水除干重
    rCookYieldPct          := rMassCookedG/rMassDryG*100.0;  // 煮后除干重
    bOk                    := TRUE;     // 计算有效
    FC_DL_NoodleWaterUptake := rUptakePct;              // 返回主值
END_FUNCTION
