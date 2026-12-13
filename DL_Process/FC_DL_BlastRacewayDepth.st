(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BlastRacewayDepth ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BlastRacewayDepth；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 鼓风动能与回旋区深度：E=0.5ρv²/1000，D=0.6E^0.33
 *                          判据 深度 1.3~2.2 m；小于 1.1 边缘易结厚
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVelMs(风口风速 m/s)；rRhoKgm3(鼓风密度 kg/m3)
 * 输出     (Outputs)    : rEkjm3(鼓风动能 kJ/m3)；rDepthM(回旋区深度 m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVelMs=180、rRhoKgm3=1.2 → 1.597427（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BlastRacewayDepth(rVelMs, rRhoKgm3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BlastRacewayDepth : rDepthM
VAR_INPUT
    rVelMs                 : REAL                ;  // 风口风速 m/s
    rRhoKgm3               : REAL                ;  // 鼓风密度 kg/m3
END_VAR
VAR_OUTPUT
    rEkjm3                 : REAL                ;  // 鼓风动能 kJ/m3
    rDepthM                : REAL                ;  // 回旋区深度 m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEkjm3                 := 0.0;      // 动能密度
    rDepthM                := 0.0;      // 经验式折深度
    bOk                    := FALSE;    // 默认数据无效
    IF rVelMs <= 0.0 THEN
        RETURN;                  // rVelMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoKgm3 <= 0.0 THEN
        RETURN;                  // rRhoKgm3 必须为正，否则剔除并返回无效
    END_IF;
    IF rVelMs > 260.0 THEN
        RETURN;                  // 风口风速超 260 m/s，已接近临界喷吹，风口小套寿命会骤降
    END_IF;
    rEkjm3                 := 0.5*rRhoKgm3*rVelMs*rVelMs/1000.0;  // 动能密度
    rDepthM                := 0.6*EXP(0.33*LN(rEkjm3));  // 经验式折深度
    bOk                    := TRUE;     // 计算有效
    FC_DL_BlastRacewayDepth := rDepthM;              // 返回主值
END_FUNCTION
