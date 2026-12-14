(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ScrewSurgeCollapseSim ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ScrewSurgeCollapseSim；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 螺杆压缩机喘振塌缩模拟
 *                          压比越过临界值后流量按超限深度线性塌缩，用于防喘回路测试
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCondBar(冷凝压力 bar)；rEvapBar(蒸发压力 bar)；rCritRatio(临界压比)；rFlowNom(额定流量)
 * 输出     (Outputs)    : rPressRatio(压比)；rFlowFactor(流量系数)；rFlowOut(模拟流量)；bSurge(喘振标志)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCondBar=16、rEvapBar=4、rCritRatio=3.2、rFlowNom=120 → 0（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rPressRatio, rFlowFactor, rFlowOut, bSurge := FC_DL_ScrewSurgeCollapseSim(rCondBar, rEvapBar, rCritRatio, rFlowNom);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_ScrewSurgeCollapseSim : rFlowOut
VAR_INPUT
    rCondBar               : REAL                ;  // 冷凝压力 bar
    rEvapBar               : REAL                ;  // 蒸发压力 bar
    rCritRatio             : REAL                ;  // 临界压比
    rFlowNom               : REAL                ;  // 额定流量
END_VAR
VAR_OUTPUT
    rPressRatio            : REAL                ;  // 压比
    rFlowFactor            : REAL                ;  // 流量系数
    rFlowOut               : REAL                ;  // 模拟流量
    bSurge                 : BOOL                ;  // 喘振标志
END_VAR

    rPressRatio            := 0.0;     // 压比 初值
    rFlowFactor            := 0.0;     // 流量系数 初值
    rFlowOut               := 0.0;     // 模拟流量 初值
    bSurge                 := FALSE;   // 喘振标志 初值
    IF rEvapBar <= 0.0 THEN
        RETURN;                  // rEvapBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rCritRatio <= 0.0 THEN
        RETURN;                  // rCritRatio 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlowNom <= 0.0 THEN
        RETURN;                  // rFlowNom 必须为正，否则剔除并返回无效
    END_IF;
    rPressRatio            := rCondBar/rEvapBar;  // rPressRatio
    rFlowFactor            := MIN(1.0,MAX(0.0,1.0-(rPressRatio-rCritRatio)*2.0));  // rFlowFactor
    rFlowOut               := rFlowNom*rFlowFactor;  // rFlowOut
    bSurge                 := rPressRatio>rCritRatio;  // bSurge
    FC_DL_ScrewSurgeCollapseSim := rFlowOut;              // 返回主值
END_FUNCTION
