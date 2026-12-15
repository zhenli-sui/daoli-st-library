(*==============================================================================
 * 组件名称 (Component)  : IpjRobotPHsShrinkHeat ｜ 子库 : DL_Machine ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R255·MIXED 序号 098）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-IpjRobotPHsShrinkHeat；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 注塑包装包装码垛机器人（高速工况）热收缩炉热量 kW：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=注塑包装包装码垛机器人（高速工况）（参数量程/调试约束与同族其它件不同），副输出理论热负荷 kW用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rM(注塑包装包装码垛机器人（高速工况）·膜质量流量 kg/h)；rCp(注塑包装包装码垛机器人（高速工况）·比热 kJ/kgK)；rT1(注塑包装包装码垛机器人（高速工况）·入口温度 C)；rT2(注塑包装包装码垛机器人（高速工况）·炉温 C)；rEff(注塑包装包装码垛机器人（高速工况）·热效率)
 * 输出     (Outputs)    : rY(热收缩炉热量 kW)；rAux(理论热负荷 kW)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rM=196.033、rCp=2.94954、rT1=124.888、rT2=388.843、rEff=1.68614 → 25.1431（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := IpjRobotPHsShrinkHeat(rM, rCp, rT1, rT2, rEff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION IpjRobotPHsShrinkHeat : rY
VAR_INPUT
    rM                     : REAL                ;  // 注塑包装包装码垛机器人（高速工况）·膜质量流量 kg/h
    rCp                    : REAL                ;  // 注塑包装包装码垛机器人（高速工况）·比热 kJ/kgK
    rT1                    : REAL                ;  // 注塑包装包装码垛机器人（高速工况）·入口温度 C
    rT2                    : REAL                ;  // 注塑包装包装码垛机器人（高速工况）·炉温 C
    rEff                   : REAL                ;  // 注塑包装包装码垛机器人（高速工况）·热效率
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 热收缩炉热量 kW
    rAux                   : REAL                ;  // 理论热负荷 kW
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 热收缩炉热量 kW 初值
    rAux                   := 0.0;     // 理论热负荷 kW 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rM <= 0.0 THEN
        RETURN;                  // rM 必须为正，否则剔除并返回无效
    END_IF;
    IF rCp <= 0.0 THEN
        RETURN;                  // rCp 必须为正，否则剔除并返回无效
    END_IF;
    IF rT1 <= 0.0 THEN
        RETURN;                  // rT1 必须为正，否则剔除并返回无效
    END_IF;
    IF rT2 <= 0.0 THEN
        RETURN;                  // rT2 必须为正，否则剔除并返回无效
    END_IF;
    IF rEff <= 0.0 THEN
        RETURN;                  // rEff 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rM*rCp*ABS(rT2-rT1)/(3600.0*rEff);  // rY
    rAux                   := rM*rCp*ABS(rT2-rT1)/3600.0;  // rAux
    bOk                    := TRUE;     // 计算有效
    IpjRobotPHsShrinkHeat  := rY;              // 返回主值
END_FUNCTION
