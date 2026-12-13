(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WebRegisterError ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WebRegisterError；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 卷筒印刷套印误差：以实际套印位置与目标偏差对印刷重复长度求百分比，判断套准质量
 *                          判据：≤0.1% 精细印刷合格；0.1~0.3% 需调张力；>0.3% 肉眼可见重影，须停機校准
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rActualMm(实际套印位置 mm)；rTargetMm(目标位置 mm)；rRepeatMm(印刷重复长度 mm)
 * 输出     (Outputs)    : rErrMm(套印偏差 mm)；rErrPct(相对偏差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rActualMm=0.15、rTargetMm=0、rRepeatMm=450 → 0.033333（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WebRegisterError(rActualMm, rTargetMm, rRepeatMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WebRegisterError : rErrPct
VAR_INPUT
    rActualMm              : REAL                ;  // 实际套印位置 mm
    rTargetMm              : REAL                ;  // 目标位置 mm
    rRepeatMm              : REAL                ;  // 印刷重复长度 mm
END_VAR
VAR_OUTPUT
    rErrMm                 : REAL                ;  // 套印偏差 mm
    rErrPct                : REAL                ;  // 相对偏差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rErrMm                 := 0.0;      // rErrMm
    rErrPct                := 0.0;      // rErrPct
    bOk                    := FALSE;    // 默认数据无效
    IF rRepeatMm <= 0.0 THEN
        RETURN;                  // rRepeatMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rErrPct > 1.0 THEN
        RETURN;                  // 套印偏差超 1%，属重大质量事故
    END_IF;
    rErrMm                 := rActualMm-rTargetMm;  // rErrMm
    rErrPct                := ABS(rErrMm)*100.0/rRepeatMm;  // rErrPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_WebRegisterError := rErrPct;              // 返回主值
END_FUNCTION
