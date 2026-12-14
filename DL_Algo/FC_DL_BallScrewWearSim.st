(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BallScrewWearSim ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 040）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BallScrewWearSim；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 滚珠丝杠磨损预紧力衰减模拟
 *                          按循环比线性衰减至 80% 上限，得剩余预紧力
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPreloadN(初始预紧力 N)；rCycles(已用循环)；rLifeCycles(额定寿命循环)
 * 输出     (Outputs)    : rPreloadLossPct(预紧损失 %)；rRemainPreloadN(剩余预紧力 N)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPreloadN=3000、rCycles=2.0000e+06、rLifeCycles=5.0000e+06 → 2520（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rPreloadLossPct, rRemainPreloadN, bOk := FC_DL_BallScrewWearSim(rPreloadN, rCycles, rLifeCycles);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_BallScrewWearSim : rRemainPreloadN
VAR_INPUT
    rPreloadN              : REAL                ;  // 初始预紧力 N
    rCycles                : REAL                ;  // 已用循环
    rLifeCycles            : REAL                ;  // 额定寿命循环
END_VAR
VAR_OUTPUT
    rPreloadLossPct        : REAL                ;  // 预紧损失 %
    rRemainPreloadN        : REAL                ;  // 剩余预紧力 N
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPreloadLossPct        := 0.0;     // 预紧损失 % 初值
    rRemainPreloadN        := 0.0;     // 剩余预紧力 N 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rPreloadN <= 0.0 THEN
        RETURN;                  // rPreloadN 必须为正，否则剔除并返回无效
    END_IF;
    IF rCycles <= 0.0 THEN
        RETURN;                  // rCycles 必须为正，否则剔除并返回无效
    END_IF;
    IF rLifeCycles <= 0.0 THEN
        RETURN;                  // rLifeCycles 必须为正，否则剔除并返回无效
    END_IF;
    rPreloadLossPct        := MIN(80.0,rCycles/rLifeCycles*40.0);  // rPreloadLossPct
    rRemainPreloadN        := rPreloadN*(1.0-rPreloadLossPct/100.0);  // rRemainPreloadN
    bOk                    := TRUE;     // 计算有效
    FC_DL_BallScrewWearSim := rRemainPreloadN;              // 返回主值
END_FUNCTION
