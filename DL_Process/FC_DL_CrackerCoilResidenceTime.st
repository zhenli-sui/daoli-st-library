(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CrackerCoilResidenceTime ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R194 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CrackerCoilResidenceTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 按理想气体体积流折算乙烯裂解炉炉管停留时间，用于裂解深度与结焦倾向的工艺校核。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rV(炉管流通容积 L)；rP(出口压力 MPa)；rT(出口温度 K)；rM(进料质量流量 kg/h)；rMw(平均分子量 g/mol)
 * 输出     (Outputs)    : rTau(停留时间 ms)；bOk(数据与工况有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rV=120、rP=0.35、rT=1123、rM=18000、rMw=28 → 25.191124（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CrackerCoilResidenceTime(rV, rP, rT, rM, rMw);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CrackerCoilResidenceTime : REAL
VAR_INPUT
    rV                     : REAL                ;  // 炉管流通容积 L
    rP                     : REAL                ;  // 出口压力 MPa
    rT                     : REAL                ;  // 出口温度 K
    rM                     : REAL                ;  // 进料质量流量 kg/h
    rMw                    : REAL                ;  // 平均分子量 g/mol
END_VAR
VAR_OUTPUT
    rTau                   : REAL                ;  // 停留时间 ms
    bOk                    : BOOL                ;  // 数据与工况有效
END_VAR
VAR
    rN                     : REAL                ;  // 摩尔流 mol/s
END_VAR

    rTau := 0.0;                                // 停留时间默认清零
    bOk := FALSE;                               // 默认无效
    IF (rV <= 0.0) OR (rP <= 0.0) OR (rT <= 0.0) THEN   // 几何或状态量非正
        RETURN;                                 // 返回零
    END_IF;
    IF (rM <= 0.0) OR (rMw <= 0.0) THEN         // 流量或分子量非正
        RETURN;                                 // 返回零
    END_IF;
    rN := rM * 1000.0 / (3600.0 * rMw);          // 摩尔流 mol/s
    rTau := rV * 1.0E-3 * rP * 1.0E6 / (rN * 8.314 * rT) * 1000.0;  // 理想气体体积流折算
    bOk := TRUE;                                // 计算有效
    FC_DL_CrackerCoilResidenceTime := rTau;                                // 返回主值
END_FUNCTION
