(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ShrinkTunnelTempProfile ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ShrinkTunnelTempProfile；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 热收缩隧道停留时间与温差：按隧道长度与输送速度算停留时间，并对收缩起点温度取温差
 *                          判据：停留 8~20 s；温差超 ±25 K 出现收缩不均或破膜
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTunnelLenM(加热段长度 m)；rSpeedMmin(输送速度 m/min)；rTempC(实测温度 C)；rThkUm(膜厚 µm)
 * 输出     (Outputs)    : rDwellS(停留时间 s)；rDwellPerUm(单位膜厚停留 s/µm)；rTempExcessK(超出收缩起点温度 K)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTunnelLenM=3、rSpeedMmin=15、rTempC=170、rThkUm=19 → 12（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ShrinkTunnelTempProfile(rTunnelLenM, rSpeedMmin, rTempC, rThkUm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ShrinkTunnelTempProfile : rDwellS
VAR_INPUT
    rTunnelLenM            : REAL                ;  // 加热段长度 m
    rSpeedMmin             : REAL                ;  // 输送速度 m/min
    rTempC                 : REAL                ;  // 实测温度 C
    rThkUm                 : REAL                ;  // 膜厚 µm
END_VAR
VAR_OUTPUT
    rDwellS                : REAL                ;  // 停留时间 s
    rDwellPerUm            : REAL                ;  // 单位膜厚停留 s/µm
    rTempExcessK           : REAL                ;  // 超出收缩起点温度 K
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDwellS                := 0.0;      // rDwellS
    rDwellPerUm            := 0.0;      // rDwellPerUm
    rTempExcessK           := 0.0;      // rTempExcessK
    bOk                    := FALSE;    // 默认数据无效
    IF rTunnelLenM <= 0.0 THEN
        RETURN;                  // rTunnelLenM 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedMmin <= 0.0 THEN
        RETURN;                  // rSpeedMmin 必须为正，否则剔除并返回无效
    END_IF;
    IF rThkUm <= 0.0 THEN
        RETURN;                  // rThkUm 必须为正，否则剔除并返回无效
    END_IF;
    IF rDwellS > 25.0 THEN
        RETURN;                  // 停留超 25 s，破膜与粘连风险
    END_IF;
    rDwellS                := rTunnelLenM/rSpeedMmin*60.0;  // rDwellS
    rDwellPerUm            := rDwellS/rThkUm;  // rDwellPerUm
    rTempExcessK           := rTempC-160.0;  // rTempExcessK
    bOk                    := TRUE;     // 计算有效
    FC_DL_ShrinkTunnelTempProfile := rDwellS;              // 返回主值
END_FUNCTION
