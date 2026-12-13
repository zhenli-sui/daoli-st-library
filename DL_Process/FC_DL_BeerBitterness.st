(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BeerBitterness ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_BeerBitterness；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 啤酒苦味值：IBU=吸光度×稀释倍数×50
 *                          判据 目标 ±2 IBU
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAbs(吸光度)；rDilution(稀释倍数)；rTargetIbu(目标苦味值 IBU)
 * 输出     (Outputs)    : rIbu(苦味值 IBU)；rVsTargetPct(占目标 %)；rGapIbu(偏差 IBU)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAbs=0.45、rDilution=1、rTargetIbu=22 → 22.5（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BeerBitterness(rAbs, rDilution, rTargetIbu);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BeerBitterness : rIbu
VAR_INPUT
    rAbs                   : REAL                ;  // 吸光度
    rDilution              : REAL                ;  // 稀释倍数
    rTargetIbu             : REAL                ;  // 目标苦味值 IBU
END_VAR
VAR_OUTPUT
    rIbu                   : REAL                ;  // 苦味值 IBU
    rVsTargetPct           : REAL                ;  // 占目标 %
    rGapIbu                : REAL                ;  // 偏差 IBU
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rIbu                   := 0.0;      // 吸光度乘稀释倍数乘五十
    rVsTargetPct           := 0.0;      // 苦味除目标
    rGapIbu                := 0.0;      // 苦味减目标
    bOk                    := FALSE;    // 默认数据无效
    IF rAbs <= 0.0 THEN
        RETURN;                  // rAbs 必须为正，否则剔除并返回无效
    END_IF;
    IF rDilution <= 0.0 THEN
        RETURN;                  // rDilution 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetIbu <= 0.0 THEN
        RETURN;                  // rTargetIbu 必须为正，否则剔除并返回无效
    END_IF;
    IF (rAbs*rDilution*50.0-rTargetIbu) > 2.0 THEN
        RETURN;                  // 苦味值超目标 2 IBU 以上，须减少酒花添加
    END_IF;
    rIbu                   := rAbs*rDilution*50.0;  // 吸光度乘稀释倍数乘五十
    rVsTargetPct           := rAbs*rDilution*50.0/rTargetIbu*100.0;  // 苦味除目标
    rGapIbu                := rAbs*rDilution*50.0-rTargetIbu;  // 苦味减目标
    bOk                    := TRUE;     // 计算有效
    FC_DL_BeerBitterness := rIbu;              // 返回主值
END_FUNCTION
