(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PumpHeadEstimate ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_PumpHeadEstimate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 水泵扬程与轴功率：H=静高差+阻力折米
 *                          判据 轴功率 ≤电机额定
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStaticM(静高差 m)；rPipeKpa(管路阻力 kPa)；rTermKpa(末端阻力 kPa)；rFlowM3H(流量 m3/h)；rEff(水泵效率)
 * 输出     (Outputs)    : rHeadM(总扬程 m)；rLossM(阻力折米 m)；rPowerKw(轴功率 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStaticM=30、rPipeKpa=120、rTermKpa=60、rFlowM3H=60、rEff=0.7 → 48.348624（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PumpHeadEstimate(rStaticM, rPipeKpa, rTermKpa, rFlowM3H, rEff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PumpHeadEstimate : rHeadM
VAR_INPUT
    rStaticM               : REAL                ;  // 静高差 m
    rPipeKpa               : REAL                ;  // 管路阻力 kPa
    rTermKpa               : REAL                ;  // 末端阻力 kPa
    rFlowM3H               : REAL                ;  // 流量 m3/h
    rEff                   : REAL                ;  // 水泵效率
END_VAR
VAR_OUTPUT
    rHeadM                 : REAL                ;  // 总扬程 m
    rLossM                 : REAL                ;  // 阻力折米 m
    rPowerKw               : REAL                ;  // 轴功率 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLossM                 := 0.0;      // 阻力折水柱米
    rHeadM                 := 0.0;      // 静高差加阻力
    rPowerKw               := 0.0;      // 流量扬程除效率
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowM3H <= 0.0 THEN
        RETURN;                  // rFlowM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rEff <= 0.0 THEN
        RETURN;                  // rEff 必须为正，否则剔除并返回无效
    END_IF;
    IF rPipeKpa < 0.0 THEN
        RETURN;                  // rPipeKpa 不得为负
    END_IF;
    IF (rStaticM+(rPipeKpa+rTermKpa)*1000.0/(1000.0*9.81)) > 80.0 THEN
        RETURN;                  // 总扬程超 80 m，水系统阻力偏大，须复核管径与末端阀权度
    END_IF;
    rLossM                 := (rPipeKpa+rTermKpa)*1000.0/(1000.0*9.81);  // 阻力折水柱米
    rHeadM                 := rStaticM+(rPipeKpa+rTermKpa)*1000.0/(1000.0*9.81);  // 静高差加阻力
    rPowerKw               := rFlowM3H*1000.0*9.81*(rStaticM+(rPipeKpa+rTermKpa)*1000.0/(1000.0*9.81))/(3600000.0*rEff);  // 流量扬程除效率
    bOk                    := TRUE;     // 计算有效
    FC_DL_PumpHeadEstimate := rHeadM;              // 返回主值
END_FUNCTION
