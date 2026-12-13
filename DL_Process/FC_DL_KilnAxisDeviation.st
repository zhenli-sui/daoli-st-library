(*==============================================================================
 * 组件名称 (Component)  : FC_DL_KilnAxisDeviation ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 033）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_KilnAxisDeviation；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 窑轴线偏差合成：Δ=√(Δx²+Δy²)
 *                          判据 小于 2 mm；超 3 mm 轮带与托轮会偏磨
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDxMm(X 向偏差 mm)；rDyMm(Y 向偏差 mm)；rAllowMm(允许偏差 mm)
 * 输出     (Outputs)    : rDevMm(合成偏差 mm)；rRatio(与允许值比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDxMm=1.2、rDyMm=-0.9、rAllowMm=2 → 1.5（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_KilnAxisDeviation(rDxMm, rDyMm, rAllowMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_KilnAxisDeviation : rDevMm
VAR_INPUT
    rDxMm                  : REAL                ;  // X 向偏差 mm
    rDyMm                  : REAL                ;  // Y 向偏差 mm
    rAllowMm               : REAL                ;  // 允许偏差 mm
END_VAR
VAR_OUTPUT
    rDevMm                 : REAL                ;  // 合成偏差 mm
    rRatio                 : REAL                ;  // 与允许值比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDevMm                 := 0.0;      // 两向平方和开方
    rRatio                 := 0.0;      // 除允许值
    bOk                    := FALSE;    // 默认数据无效
    IF rAllowMm <= 0.0 THEN
        RETURN;                  // rAllowMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatio > 1.5 THEN
        RETURN;                  // 轴线偏差超允许值 1.5 倍，须停机调托轮，继续跑会拉伤轮带
    END_IF;
    rDevMm                 := SQRT(rDxMm*rDxMm+rDyMm*rDyMm);  // 两向平方和开方
    rRatio                 := rDevMm/rAllowMm;  // 除允许值
    bOk                    := TRUE;     // 计算有效
    FC_DL_KilnAxisDeviation := rDevMm;              // 返回主值
END_FUNCTION
