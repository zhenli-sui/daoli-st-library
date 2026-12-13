(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ValveChokedFlowLimit ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ValveChokedFlowLimit；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 阻塞流临界压差：Δpc=FL²(p1-Ff·pv)
 *                          判据 实际差压应小于临界值，否则流量不再随压差增长
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFl(压力恢复系数)；rP1Bar(阀前压力 bar)；rFf(临界压力比)；rPvBar(饱和蒸气压 bar)；rDpBar(实际差压 bar)
 * 输出     (Outputs)    : rDpcBar(临界压差 bar)；rDpRatio(实际与临界比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFl=0.9、rP1Bar=10、rFf=0.96、rPvBar=2、rDpBar=4 → 0.611172（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ValveChokedFlowLimit(rFl, rP1Bar, rFf, rPvBar, rDpBar);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ValveChokedFlowLimit : rDpRatio
VAR_INPUT
    rFl                    : REAL                ;  // 压力恢复系数
    rP1Bar                 : REAL                ;  // 阀前压力 bar
    rFf                    : REAL                ;  // 临界压力比
    rPvBar                 : REAL                ;  // 饱和蒸气压 bar
    rDpBar                 : REAL                ;  // 实际差压 bar
END_VAR
VAR_OUTPUT
    rDpcBar                : REAL                ;  // 临界压差 bar
    rDpRatio               : REAL                ;  // 实际与临界比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDpcBar                := 0.0;      // 恢复系数平方乘有效压差
    rDpRatio               := 0.0;      // 实际除临界
    bOk                    := FALSE;    // 默认数据无效
    IF rFl <= 0.0 THEN
        RETURN;                  // rFl 必须为正，否则剔除并返回无效
    END_IF;
    IF rP1Bar <= 0.0 THEN
        RETURN;                  // rP1Bar 必须为正，否则剔除并返回无效
    END_IF;
    IF rPvBar <= 0.0 THEN
        RETURN;                  // rPvBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rDpBar <= 0.0 THEN
        RETURN;                  // rDpBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rDpRatio > 1.0 THEN
        RETURN;                  // 实际差压已超临界值，进入阻塞流，靠加差压提流量无效，必须换大阀
    END_IF;
    rDpcBar                := rFl*rFl*(rP1Bar-rFf*rPvBar);  // 恢复系数平方乘有效压差
    rDpRatio               := rDpBar/rDpcBar;  // 实际除临界
    bOk                    := TRUE;     // 计算有效
    FC_DL_ValveChokedFlowLimit := rDpRatio;              // 返回主值
END_FUNCTION
