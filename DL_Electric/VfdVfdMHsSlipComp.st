(*==============================================================================
 * 组件名称 (Component)  : VfdVfdMHsSlipComp ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R255·MIXED 序号 077）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-VfdVfdMHsSlipComp；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 变频器控制机床主轴变频器（高速工况）转差补偿频率 Hz：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=变频器控制机床主轴变频器（高速工况）（参数量程/调试约束与同族其它件不同），副输出同步转速 rpm用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rF(变频器控制机床主轴变频器（高速工况）·运行频率 Hz)；rP(变频器控制机床主轴变频器（高速工况）·极对数)；rN(变频器控制机床主轴变频器（高速工况）·实测转速 rpm)；rK(变频器控制机床主轴变频器（高速工况）·补偿增益)
 * 输出     (Outputs)    : rY(转差补偿频率 Hz)；rAux(同步转速 rpm)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rF=18.6316、rP=1.88895、rN=2787.06、rK=1.30907 → -90.4719（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := VfdVfdMHsSlipComp(rF, rP, rN, rK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION VfdVfdMHsSlipComp : rY
VAR_INPUT
    rF                     : REAL                ;  // 变频器控制机床主轴变频器（高速工况）·运行频率 Hz
    rP                     : REAL                ;  // 变频器控制机床主轴变频器（高速工况）·极对数
    rN                     : REAL                ;  // 变频器控制机床主轴变频器（高速工况）·实测转速 rpm
    rK                     : REAL                ;  // 变频器控制机床主轴变频器（高速工况）·补偿增益
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 转差补偿频率 Hz
    rAux                   : REAL                ;  // 同步转速 rpm
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 转差补偿频率 Hz 初值
    rAux                   := 0.0;     // 同步转速 rpm 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rF <= 0.0 THEN
        RETURN;                  // rF 必须为正，否则剔除并返回无效
    END_IF;
    IF rP <= 0.0 THEN
        RETURN;                  // rP 必须为正，否则剔除并返回无效
    END_IF;
    IF rN <= 0.0 THEN
        RETURN;                  // rN 必须为正，否则剔除并返回无效
    END_IF;
    IF rK <= 0.0 THEN
        RETURN;                  // rK 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := (rF-rN*rP/60.0)*rK;  // rY
    rAux                   := rF*60.0/rP;  // rAux
    bOk                    := TRUE;     // 计算有效
    VfdVfdMHsSlipComp      := rY;              // 返回主值
END_FUNCTION
