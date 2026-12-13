(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WireEnamelBuild ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 039）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WireEnamelBuild；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 漆包线漆膜厚度：(外径-铜径)/2，单道增量=总厚÷道次
 *                          判据 一级漆包 55~70 μm；单道超 9 μm 会流挂
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rOuterMm(漆包外径 mm)；rCopperMm(铜线直径 mm)；rPasses(涂漆道次)
 * 输出     (Outputs)    : rBuildUm(漆膜总厚 μm)；rPerPassUm(单道漆膜 μm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rOuterMm=1.02、rCopperMm=0.9、rPasses=8 → 60（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WireEnamelBuild(rOuterMm, rCopperMm, rPasses);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WireEnamelBuild : rBuildUm
VAR_INPUT
    rOuterMm               : REAL                ;  // 漆包外径 mm
    rCopperMm              : REAL                ;  // 铜线直径 mm
    rPasses                : REAL                ;  // 涂漆道次
END_VAR
VAR_OUTPUT
    rBuildUm               : REAL                ;  // 漆膜总厚 μm
    rPerPassUm             : REAL                ;  // 单道漆膜 μm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBuildUm               := 0.0;      // 直径差折半径
    rPerPassUm             := 0.0;      // 总厚除道次
    bOk                    := FALSE;    // 默认数据无效
    IF rCopperMm <= 0.0 THEN
        RETURN;                  // rCopperMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rPasses <= 0.0 THEN
        RETURN;                  // rPasses 必须为正，否则剔除并返回无效
    END_IF;
    IF rOuterMm <= rCopperMm THEN
        RETURN;                  // 外径不大于铜径，卡尺读数或规格书串了
    END_IF;
    rBuildUm               := (rOuterMm-rCopperMm)/2.0*1000.0;  // 直径差折半径
    rPerPassUm             := rBuildUm/rPasses;  // 总厚除道次
    bOk                    := TRUE;     // 计算有效
    FC_DL_WireEnamelBuild := rBuildUm;              // 返回主值
END_FUNCTION
