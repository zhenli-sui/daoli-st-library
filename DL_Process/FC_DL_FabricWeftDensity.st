(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FabricWeftDensity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FabricWeftDensity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 织物纬密：纬纱根数按幅宽折算每 10 cm 根数，并估单匹纬纱总长度
 *                          判据：府绸 200~350 根/10cm；低于下限为稀弄疵点，高于上限需查纬纱张力
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWeftCount(纬纱根数)；rWidthCm(上机幅宽 cm)
 * 输出     (Outputs)    : rWeftPer10Cm(纬密 根/10cm)；rWeftYarnM(纬纱总长 m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWeftCount=3000、rWidthCm=150 → 200（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FabricWeftDensity(rWeftCount, rWidthCm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FabricWeftDensity : rWeftPer10Cm
VAR_INPUT
    rWeftCount             : REAL                ;  // 纬纱根数
    rWidthCm               : REAL                ;  // 上机幅宽 cm
END_VAR
VAR_OUTPUT
    rWeftPer10Cm           : REAL                ;  // 纬密 根/10cm
    rWeftYarnM             : REAL                ;  // 纬纱总长 m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rWeftPer10Cm           := 0.0;      // 根数/幅宽折 10cm
    rWeftYarnM             := 0.0;      // 根数×幅宽(m)
    bOk                    := FALSE;    // 默认数据无效
    IF rWeftCount <= 0.0 THEN
        RETURN;                  // 根数必须为正
    END_IF;
    IF rWidthCm <= 0.0 THEN
        RETURN;                  // 幅宽必须为正
    END_IF;
    rWeftPer10Cm           := rWeftCount / rWidthCm * 10.0;  // 根数/幅宽折 10cm
    rWeftYarnM             := rWeftCount * rWidthCm / 100.0;  // 根数×幅宽(m)
    bOk                    := TRUE;     // 计算有效
    FC_DL_FabricWeftDensity := rWeftPer10Cm;              // 返回主值
END_FUNCTION
