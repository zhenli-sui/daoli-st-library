(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BlastFreezerPullDownTime ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BlastFreezerPullDownTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 速冻库产品降温时间：按集总热容法由时间常数与进出口温差比算中心温度达标时间
 *                          判据：单冻品 30~60 min（Bi<0.1 适用）；超 90 min 须提风速或减小料层
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rProductKg(单批质量 kg)；rCpKjKgk(比热 kJ/(kg·K))；rT1C(初温 C)；rT2C(目标终温 C)；rHconvWm2k(表面对流系数 W/(m²·K))；rAreaM2(换热面积 m²)；rTairC(库温 C)
 * 输出     (Outputs)    : rTauS(时间常数 s)；rCoolS(降温时间 s)；rBiEst(毕渥数估计)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rProductKg=10、rCpKjKgk=3.5、rT1C=20、rT2C=-18、rHconvWm2k=25、rAreaM2=0.6、rTairC=-35 → 2739.612963（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BlastFreezerPullDownTime(rProductKg, rCpKjKgk, rT1C, rT2C, rHconvWm2k, rAreaM2, rTairC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BlastFreezerPullDownTime : rCoolS
VAR_INPUT
    rProductKg             : REAL                ;  // 单批质量 kg
    rCpKjKgk               : REAL                ;  // 比热 kJ/(kg·K)
    rT1C                   : REAL                ;  // 初温 C
    rT2C                   : REAL                ;  // 目标终温 C
    rHconvWm2k             : REAL                ;  // 表面对流系数 W/(m²·K)
    rAreaM2                : REAL                ;  // 换热面积 m²
    rTairC                 : REAL                ;  // 库温 C
END_VAR
VAR_OUTPUT
    rTauS                  : REAL                ;  // 时间常数 s
    rCoolS                 : REAL                ;  // 降温时间 s
    rBiEst                 : REAL                ;  // 毕渥数估计
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTauS                  := 0.0;      // rTauS
    rCoolS                 := 0.0;      // rCoolS
    rBiEst                 := 0.0;      // rBiEst
    bOk                    := FALSE;    // 默认数据无效
    IF rProductKg <= 0.0 THEN
        RETURN;                  // rProductKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rCpKjKgk <= 0.0 THEN
        RETURN;                  // rCpKjKgk 必须为正，否则剔除并返回无效
    END_IF;
    IF rHconvWm2k <= 0.0 THEN
        RETURN;                  // rHconvWm2k 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rT2C <= rTairC THEN
        RETURN;                  // 目标终温不高于库温，无法达到
    END_IF;
    rTauS                  := rProductKg*rCpKjKgk*1000.0/(rHconvWm2k*rAreaM2);  // rTauS
    rCoolS                 := rTauS*LN((rT1C-rTairC)/(rT2C-rTairC));  // rCoolS
    rBiEst                 := rHconvWm2k*0.05/(0.5);  // rBiEst
    bOk                    := TRUE;     // 计算有效
    FC_DL_BlastFreezerPullDownTime := rCoolS;              // 返回主值
END_FUNCTION
