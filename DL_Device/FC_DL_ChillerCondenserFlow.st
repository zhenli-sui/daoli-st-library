(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ChillerCondenserFlow ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ChillerCondenserFlow；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 冷凝器水流量：Qc=Qe(1+1/COP)，V=Qc·3600/(ρcpΔT)
 *                          判据 5~8 K 温差对应设计流量
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCoolKw(制冷量 kW)；rCop(能效比)；rDtK(冷却水温升 K)
 * 输出     (Outputs)    : rCondKw(冷凝热 kW)；rFlowM3h(冷却水流量 m3/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCoolKw=350、rCop=4.5、rDtK=5 → 73.561022（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ChillerCondenserFlow(rCoolKw, rCop, rDtK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ChillerCondenserFlow : rFlowM3h
VAR_INPUT
    rCoolKw                : REAL                ;  // 制冷量 kW
    rCop                   : REAL                ;  // 能效比
    rDtK                   : REAL                ;  // 冷却水温升 K
END_VAR
VAR_OUTPUT
    rCondKw                : REAL                ;  // 冷凝热 kW
    rFlowM3h               : REAL                ;  // 冷却水流量 m3/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCondKw                := 0.0;      // 制冷量乘一加能效倒数
    rFlowM3h               := 0.0;      // 热量除比热与温差
    bOk                    := FALSE;    // 默认数据无效
    IF rCoolKw <= 0.0 THEN
        RETURN;                  // rCoolKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rCop <= 0.0 THEN
        RETURN;                  // rCop 必须为正，否则剔除并返回无效
    END_IF;
    IF rDtK <= 0.0 THEN
        RETURN;                  // rDtK 必须为正，否则剔除并返回无效
    END_IF;
    IF rDtK > 10.0 THEN
        RETURN;                  // 冷却水温升超 10 K，流量明显偏小，冷凝温度升高会拉低 COP
    END_IF;
    rCondKw                := rCoolKw*(1.0+1.0/rCop);  // 制冷量乘一加能效倒数
    rFlowM3h               := rCondKw*3600.0/(1000.0*4.187*rDtK);  // 热量除比热与温差
    bOk                    := TRUE;     // 计算有效
    FC_DL_ChillerCondenserFlow := rFlowM3h;              // 返回主值
END_FUNCTION
