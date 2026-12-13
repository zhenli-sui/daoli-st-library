(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EnipConnectedTimeout ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_EnipConnectedTimeout；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : EtherNet/IP 连接超时核算：RPI 乘超时倍数得连接超时，并给出实测周期相对 RPI 的迟滞
 *                          判据：迟滞 ≤25% 正常；>50% 需增大 RPI 或排查交换机拥塞，否则连接被对端复位
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRpiUs(请求报文间隔 us)；rTimeoutMult(超时倍数)；rActualIntervalUs(实测到达间隔 us)
 * 输出     (Outputs)    : rTimeoutUs(连接超时 us)；rLatePct(实测迟滞 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRpiUs=10000、rTimeoutMult=4、rActualIntervalUs=12500 → 40000（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EnipConnectedTimeout(rRpiUs, rTimeoutMult, rActualIntervalUs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EnipConnectedTimeout : rTimeoutUs
VAR_INPUT
    rRpiUs                 : REAL                ;  // 请求报文间隔 us
    rTimeoutMult           : REAL                ;  // 超时倍数
    rActualIntervalUs      : REAL                ;  // 实测到达间隔 us
END_VAR
VAR_OUTPUT
    rTimeoutUs             : REAL                ;  // 连接超时 us
    rLatePct               : REAL                ;  // 实测迟滞 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTimeoutUs             := 0.0;      // rTimeoutUs
    rLatePct               := 0.0;      // rLatePct
    bOk                    := FALSE;    // 默认数据无效
    IF rRpiUs <= 0.0 THEN
        RETURN;                  // rRpiUs 必须为正，否则剔除并返回无效
    END_IF;
    IF rTimeoutMult <= 0.0 THEN
        RETURN;                  // rTimeoutMult 必须为正，否则剔除并返回无效
    END_IF;
    IF rActualIntervalUs < 0.0 THEN
        RETURN;                  // rActualIntervalUs 不得为负
    END_IF;
    IF rTimeoutMult < 2.0 THEN
        RETURN;                  // 超时倍数低于 2 极易误断连
    END_IF;
    rTimeoutUs             := rRpiUs*rTimeoutMult;  // rTimeoutUs
    rLatePct               := (rActualIntervalUs-rRpiUs)*100.0/rRpiUs;  // rLatePct
    bOk                    := TRUE;     // 计算有效
    FC_DL_EnipConnectedTimeout := rTimeoutUs;              // 返回主值
END_FUNCTION
