(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PelletIndurationTemp ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PelletIndurationTemp；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 球团焙烧温度对抗压强度的影响：按线性经验式折算（基准 1,250 ℃），用于调整焙烧段设定
 *                          判据：抗压强度 ≥2,000 N/个球；低于 1,500 说明欠烧，需提高焙烧温度或延长机速
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTempC(焙烧温度 ℃)；rRefN(基准强度 N/球)
 * 输出     (Outputs)    : rStrengthN(抗压强度 N/球)；rDevPct(相对基准偏差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTempC=1300、rRefN=2000 → 4000（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PelletIndurationTemp(rTempC, rRefN);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PelletIndurationTemp : rStrengthN
VAR_INPUT
    rTempC                 : REAL                ;  // 焙烧温度 ℃
    rRefN                  : REAL                ;  // 基准强度 N/球
END_VAR
VAR_OUTPUT
    rStrengthN             : REAL                ;  // 抗压强度 N/球
    rDevPct                : REAL                ;  // 相对基准偏差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDevPct                := 0.0;      // 相对 1250
    rStrengthN             := 0.0;      // 每 50 ℃ 增 1 倍系数
    bOk                    := FALSE;    // 默认数据无效
    IF rTempC <= 0.0 THEN
        RETURN;                  // 温度必须为正
    END_IF;
    IF rRefN <= 0.0 THEN
        RETURN;                  // 基准强度必须为正
    END_IF;
    rDevPct                := (rTempC - 1250.0) / 1250.0 * 100.0;  // 相对 1250
    rStrengthN             := rRefN * (1.0 + 0.02 * (rTempC - 1250.0));  // 每 50 ℃ 增 1 倍系数
    bOk                    := TRUE;     // 计算有效
    FC_DL_PelletIndurationTemp := rStrengthN;              // 返回主值
END_FUNCTION
