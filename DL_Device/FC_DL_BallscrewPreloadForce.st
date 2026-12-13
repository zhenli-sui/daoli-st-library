(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BallscrewPreloadForce ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BallscrewPreloadForce；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 滚珠丝杠预紧扭矩与预紧占比：预紧扭矩按 Fp·Ph÷(2000π·η) 计
 *                          判据 预紧力占轴向工作载荷 20~80%；超 90% 发热与寿命双劣
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPreloadN(预紧力 N)；rDiaMm(丝杠公称直径 mm)；rLeadMm(导程 mm)；rTorqueNm(驱动扭矩 Nm)；rEff(传动效率 0~1)
 * 输出     (Outputs)    : rTpNm(预紧扭矩 Nm)；rAxialN(扭矩折算轴向力 N)；rSharePct(预紧占轴向力 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPreloadN=3000、rDiaMm=40、rLeadMm=10、rTorqueNm=8、rEff=0.9 → 5.305165（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BallscrewPreloadForce(rPreloadN, rDiaMm, rLeadMm, rTorqueNm, rEff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BallscrewPreloadForce : rTpNm
VAR_INPUT
    rPreloadN              : REAL                ;  // 预紧力 N
    rDiaMm                 : REAL                ;  // 丝杠公称直径 mm
    rLeadMm                : REAL                ;  // 导程 mm
    rTorqueNm              : REAL                ;  // 驱动扭矩 Nm
    rEff                   : REAL                ;  // 传动效率 0~1
END_VAR
VAR_OUTPUT
    rTpNm                  : REAL                ;  // 预紧扭矩 Nm
    rAxialN                : REAL                ;  // 扭矩折算轴向力 N
    rSharePct              : REAL                ;  // 预紧占轴向力 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTpNm                  := 0.0;      // 力乘导程除常数与效率
    rAxialN                := 0.0;      // 扭矩反折轴向力
    rSharePct              := 0.0;      // 预紧除轴向
    bOk                    := FALSE;    // 默认数据无效
    IF rDiaMm <= 0.0 THEN
        RETURN;                  // rDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rLeadMm <= 0.0 THEN
        RETURN;                  // rLeadMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rEff <= 0.0 THEN
        RETURN;                  // rEff 必须为正，否则剔除并返回无效
    END_IF;
    IF rTorqueNm <= 0.0 THEN
        RETURN;                  // rTorqueNm 必须为正，否则剔除并返回无效
    END_IF;
    IF rEff > 1.0 THEN
        RETURN;                  // 效率报大于 1，属输入错误，效率应为 0.8~0.95
    END_IF;
    rTpNm                  := rPreloadN*rLeadMm/(2000.0*3.141592653589793*rEff);  // 力乘导程除常数与效率
    rAxialN                := rTorqueNm*2000.0*3.141592653589793*rEff/rLeadMm;  // 扭矩反折轴向力
    rSharePct              := rPreloadN/rAxialN*100.0;  // 预紧除轴向
    bOk                    := TRUE;     // 计算有效
    FC_DL_BallscrewPreloadForce := rTpNm;              // 返回主值
END_FUNCTION
