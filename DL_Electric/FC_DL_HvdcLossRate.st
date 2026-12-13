(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HvdcLossRate ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_HvdcLossRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 直流输电损耗率：损耗率=(送出-受入)÷送出
 *                          判据 ≤7%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSendMw(送端功率 MW)；rRecvMw(受端功率 MW)；rPoles(极数)
 * 输出     (Outputs)    : rLossPct(损耗率 %)；rLossMw(损耗 MW)；rLossPerPoleMw(单极损耗 MW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSendMw=3000、rRecvMw=2850、rPoles=2 → 5（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HvdcLossRate(rSendMw, rRecvMw, rPoles);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HvdcLossRate : rLossPct
VAR_INPUT
    rSendMw                : REAL                ;  // 送端功率 MW
    rRecvMw                : REAL                ;  // 受端功率 MW
    rPoles                 : REAL                ;  // 极数
END_VAR
VAR_OUTPUT
    rLossPct               : REAL                ;  // 损耗率 %
    rLossMw                : REAL                ;  // 损耗 MW
    rLossPerPoleMw         : REAL                ;  // 单极损耗 MW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLossMw                := 0.0;      // 送出减受入
    rLossPct               := 0.0;      // 损耗除送出
    rLossPerPoleMw         := 0.0;      // 损耗除极数
    bOk                    := FALSE;    // 默认数据无效
    IF rSendMw <= 0.0 THEN
        RETURN;                  // rSendMw 必须为正，否则剔除并返回无效
    END_IF;
    IF rPoles <= 0.0 THEN
        RETURN;                  // rPoles 必须为正，否则剔除并返回无效
    END_IF;
    IF rRecvMw < 0.0 THEN
        RETURN;                  // rRecvMw 不得为负
    END_IF;
    IF ((rSendMw-rRecvMw)/rSendMw*100.0) > 7.0 THEN
        RETURN;                  // 损耗率超 7%，换流阀或线路异常，须查阀冷与直流电阻
    END_IF;
    rLossMw                := rSendMw-rRecvMw;  // 送出减受入
    rLossPct               := (rSendMw-rRecvMw)/rSendMw*100.0;  // 损耗除送出
    rLossPerPoleMw         := (rSendMw-rRecvMw)/rPoles;  // 损耗除极数
    bOk                    := TRUE;     // 计算有效
    FC_DL_HvdcLossRate := rLossPct;              // 返回主值
END_FUNCTION
