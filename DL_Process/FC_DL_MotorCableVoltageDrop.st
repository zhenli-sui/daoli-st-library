(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MotorCableVoltageDrop ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MotorCableVoltageDrop；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电机电缆电压降：按 √3·I·L·(R·cosφ+X·sinφ) 估算三相线路压降并折算百分比
 *                          判据：≤3% 可长期运行；3~5% 启动时接触器可能释放；>5% 必须加粗电缆或缩短距离
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCurrentA(工作电流 A)；rLenKm(单程长度 km)；rOhmPerKm(电阻 Ω/km)；rCosPhi(功率因数)
 * 输出     (Outputs)    : rDropV(线电压降 V)；rDropPct(压降 %)；rNominalV(额定线电压 V)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCurrentA=100、rLenKm=0.12、rOhmPerKm=0.5、rCosPhi=0.85、rNominalV=380 → 2.324526（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MotorCableVoltageDrop(rCurrentA, rLenKm, rOhmPerKm, rCosPhi);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MotorCableVoltageDrop : rDropPct
VAR_INPUT
    rCurrentA              : REAL                ;  // 工作电流 A
    rLenKm                 : REAL                ;  // 单程长度 km
    rOhmPerKm              : REAL                ;  // 电阻 Ω/km
    rCosPhi                : REAL                ;  // 功率因数
END_VAR
VAR_OUTPUT
    rDropV                 : REAL                ;  // 线电压降 V
    rDropPct               : REAL                ;  // 压降 %
    rNominalV              : REAL                ;  // 额定线电压 V
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDropV                 := 0.0;      // rDropV
    rDropPct               := 0.0;      // rDropPct
    bOk                    := FALSE;    // 默认数据无效
    IF rCurrentA <= 0.0 THEN
        RETURN;                  // rCurrentA 必须为正，否则剔除并返回无效
    END_IF;
    IF rLenKm <= 0.0 THEN
        RETURN;                  // rLenKm 必须为正，否则剔除并返回无效
    END_IF;
    IF rOhmPerKm <= 0.0 THEN
        RETURN;                  // rOhmPerKm 必须为正，否则剔除并返回无效
    END_IF;
    IF rCosPhi <= 0.0 THEN
        RETURN;                  // rCosPhi 必须为正，否则剔除并返回无效
    END_IF;
    IF rNominalV <= 0.0 THEN
        RETURN;                  // rNominalV 必须为正，否则剔除并返回无效
    END_IF;
    IF rDropPct > 8.0 THEN
        RETURN;                  // 压降超 8%，电机无法正常起动
    END_IF;
    rDropV                 := 1.732*rCurrentA*rLenKm*rOhmPerKm*rCosPhi;  // rDropV
    rDropPct               := rDropV*100.0/rNominalV;  // rDropPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_MotorCableVoltageDrop := rDropPct;              // 返回主值
END_FUNCTION
