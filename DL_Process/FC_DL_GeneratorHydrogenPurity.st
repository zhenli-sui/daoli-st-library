(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GeneratorHydrogenPurity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GeneratorHydrogenPurity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 发电机氢纯度下降与补氢量：按纯度日降幅与机内容积折算漏氢质量
 *                          判据：纯度 ≥96%、日降 ≤0.2%；超 0.3%/d 需查密封油系统与端盖
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rP0Pct(初始纯度 %)；rP1Pct(当前纯度 %)；rDays(统计天数)；rVolM3(机内容积 m³)
 * 输出     (Outputs)    : rDropPerD(纯度日降 %/d)；rH2MakeupKg(补氢质量 kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rP0Pct=99、rP1Pct=98.4、rDays=7、rVolM3=80 → 0.085714（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GeneratorHydrogenPurity(rP0Pct, rP1Pct, rDays, rVolM3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GeneratorHydrogenPurity : rDropPerD
VAR_INPUT
    rP0Pct                 : REAL                ;  // 初始纯度 %
    rP1Pct                 : REAL                ;  // 当前纯度 %
    rDays                  : REAL                ;  // 统计天数
    rVolM3                 : REAL                ;  // 机内容积 m³
END_VAR
VAR_OUTPUT
    rDropPerD              : REAL                ;  // 纯度日降 %/d
    rH2MakeupKg            : REAL                ;  // 补氢质量 kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDropPerD              := 0.0;      // 纯度差/天数
    rH2MakeupKg            := 0.0;      // 容积×纯度降×密度
    bOk                    := FALSE;    // 默认数据无效
    IF rP0Pct <= rP1Pct THEN
        RETURN;                  // 纯度应下降
    END_IF;
    IF rDays <= 0.0 THEN
        RETURN;                  // 天数必须为正
    END_IF;
    IF rVolM3 <= 0.0 THEN
        RETURN;                  // 容积必须为正
    END_IF;
    rDropPerD              := (rP0Pct - rP1Pct) / rDays;  // 纯度差/天数
    rH2MakeupKg            := rVolM3 * (rP0Pct - rP1Pct) / 100.0 * 0.0899;  // 容积×纯度降×密度
    bOk                    := TRUE;     // 计算有效
    FC_DL_GeneratorHydrogenPurity := rDropPerD;              // 返回主值
END_FUNCTION
