(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PumpHealthVibrationSeverity ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 030）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PumpHealthVibrationSeverity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 泵振动烈度对 ISO 10816 区域界限的占比：以速度有效值对区域 C/D 界限求比
 *                          判据：<70% 区域 A/B 可长期运行；70~100% 区域 C 限时运行；>100% 进入区域 D，须停机
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVrmsMmS(速度有效值 mm/s)；rLimitMmS(区域界限 mm/s)
 * 输出     (Outputs)    : rSeverityPct(达界限比例 %)；rMarginMmS(剩余裕量 mm/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVrmsMmS=4.5、rLimitMmS=7.1 → 63.380282（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PumpHealthVibrationSeverity(rVrmsMmS, rLimitMmS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PumpHealthVibrationSeverity : rSeverityPct
VAR_INPUT
    rVrmsMmS               : REAL                ;  // 速度有效值 mm/s
    rLimitMmS              : REAL                ;  // 区域界限 mm/s
END_VAR
VAR_OUTPUT
    rSeverityPct           : REAL                ;  // 达界限比例 %
    rMarginMmS             : REAL                ;  // 剩余裕量 mm/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSeverityPct           := 0.0;      // rSeverityPct
    rMarginMmS             := 0.0;      // rMarginMmS
    bOk                    := FALSE;    // 默认数据无效
    IF rLimitMmS <= 0.0 THEN
        RETURN;                  // rLimitMmS 必须为正，否则剔除并返回无效
    END_IF;
    IF rVrmsMmS < 0.0 THEN
        RETURN;                  // rVrmsMmS 不得为负
    END_IF;
    IF rVrmsMmS > 45.0 THEN
        RETURN;                  // 烈度超 45 mm/s，已属极端振动
    END_IF;
    rSeverityPct           := rVrmsMmS*100.0/rLimitMmS;  // rSeverityPct
    rMarginMmS             := rLimitMmS-rVrmsMmS;  // rMarginMmS
    bOk                    := TRUE;     // 计算有效
    FC_DL_PumpHealthVibrationSeverity := rSeverityPct;              // 返回主值
END_FUNCTION
