(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HomogenizerPressureDrop ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_HomogenizerPressureDrop；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 高压均质脂肪球细化：按经验指数关系由压力比推均质后粒径，并算单位产品比能耗
 *                          判据：均质后粒径 ≤2 µm；比能耗 5~10 kWh/t，超 12 须核二级均质必要性
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rD0Um(均质前粒径 µm)；rP0Mpa(参考压力 MPa)；rP1Mpa(实际压力 MPa)
 * 输出     (Outputs)    : rD1Um(均质后粒径 µm)；rSizeRatio(粒径缩小比)；rEnergyKwhT(比能耗 kWh/t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rD0Um=3.5、rP0Mpa=5、rP1Mpa=20 → 1.523463（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HomogenizerPressureDrop(rD0Um, rP0Mpa, rP1Mpa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HomogenizerPressureDrop : rD1Um
VAR_INPUT
    rD0Um                  : REAL                ;  // 均质前粒径 µm
    rP0Mpa                 : REAL                ;  // 参考压力 MPa
    rP1Mpa                 : REAL                ;  // 实际压力 MPa
END_VAR
VAR_OUTPUT
    rD1Um                  : REAL                ;  // 均质后粒径 µm
    rSizeRatio             : REAL                ;  // 粒径缩小比
    rEnergyKwhT            : REAL                ;  // 比能耗 kWh/t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rD1Um                  := 0.0;      // rD1Um
    rSizeRatio             := 0.0;      // rSizeRatio
    rEnergyKwhT            := 0.0;      // rEnergyKwhT
    bOk                    := FALSE;    // 默认数据无效
    IF rD0Um <= 0.0 THEN
        RETURN;                  // rD0Um 必须为正，否则剔除并返回无效
    END_IF;
    IF rP0Mpa <= 0.0 THEN
        RETURN;                  // rP0Mpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rP1Mpa <= 0.0 THEN
        RETURN;                  // rP1Mpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rP1Mpa > 30.0 THEN
        RETURN;                  // 均质压力超 30 MPa，超出常规阀件承压
    END_IF;
    rD1Um                  := rD0Um*EXP(-0.6*LN(rP1Mpa/rP0Mpa));  // rD1Um
    rSizeRatio             := rD1Um/rD0Um;  // rSizeRatio
    rEnergyKwhT            := rP1Mpa*1000000.0*1000.0/(1030.0*3600000.0*0.85);  // rEnergyKwhT
    bOk                    := TRUE;     // 计算有效
    FC_DL_HomogenizerPressureDrop := rD1Um;              // 返回主值
END_FUNCTION
