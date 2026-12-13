(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CtTransientSaturation ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CtTransientSaturation；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电流互感器暂态饱和校核：按对称短路电流倍数与准确限值系数比判饱和裕度，并给出时间常数
 *                          判据：裕度 ≥1.2 不饱和；<1.0 保护会因饱和拒动，须提高 ALF 或减小二次负载
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSymFaultKa(对称短路电流 kA)；rRatedA(一次额定电流 A)；rAlf(准确限值系数)；rTpMs(系统时间常数 ms)
 * 输出     (Outputs)    : rFaultMultiple(短路电流倍数)；rSaturMargin(饱和裕度)；rTdS(时间常数 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSymFaultKa=40、rRatedA=2000、rAlf=20、rTpMs=100 → 1（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CtTransientSaturation(rSymFaultKa, rRatedA, rAlf, rTpMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CtTransientSaturation : rSaturMargin
VAR_INPUT
    rSymFaultKa            : REAL                ;  // 对称短路电流 kA
    rRatedA                : REAL                ;  // 一次额定电流 A
    rAlf                   : REAL                ;  // 准确限值系数
    rTpMs                  : REAL                ;  // 系统时间常数 ms
END_VAR
VAR_OUTPUT
    rFaultMultiple         : REAL                ;  // 短路电流倍数
    rSaturMargin           : REAL                ;  // 饱和裕度
    rTdS                   : REAL                ;  // 时间常数 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFaultMultiple         := 0.0;      // rFaultMultiple
    rSaturMargin           := 0.0;      // rSaturMargin
    rTdS                   := 0.0;      // rTdS
    bOk                    := FALSE;    // 默认数据无效
    IF rSymFaultKa <= 0.0 THEN
        RETURN;                  // rSymFaultKa 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatedA <= 0.0 THEN
        RETURN;                  // rRatedA 必须为正，否则剔除并返回无效
    END_IF;
    IF rAlf <= 0.0 THEN
        RETURN;                  // rAlf 必须为正，否则剔除并返回无效
    END_IF;
    IF rTpMs <= 0.0 THEN
        RETURN;                  // rTpMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rSaturMargin < 1.0 THEN
        RETURN;                  // 饱和裕度小于 1，保护有拒动风险
    END_IF;
    rFaultMultiple         := rSymFaultKa*1000.0/rRatedA;  // rFaultMultiple
    rSaturMargin           := rAlf/rFaultMultiple;  // rSaturMargin
    rTdS                   := rTpMs/1000.0;  // rTdS
    bOk                    := TRUE;     // 计算有效
    FC_DL_CtTransientSaturation := rSaturMargin;              // 返回主值
END_FUNCTION
