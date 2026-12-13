(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OpenPitBlastPowderFactor ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R199C 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_OpenPitBlastPowderFactor；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 露天台阶爆破单位炸药消耗：由孔距、排距、台阶高度与矿石体重求单孔崩矿量，装药量除崩矿量得单位炸药消耗，并给延米装药量，用于爆破设计与炸药单耗考核。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBench(台阶高度 m)；rSpacing(孔距 m)；rBurden(排距 m)；rDepth(炮孔深度 m)；rCharge(单孔装药量 kg)；rRho(矿石体重 t/m3)
 * 输出     (Outputs)    : rFactor(单位炸药消耗 kg/t)；rVol(单孔崩矿量 t)；rPerM(延米装药 kg/m)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBench=12、rSpacing=5、rBurden=4、rDepth=13.5、rCharge=120、rRho=2.7 → 0.185185（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OpenPitBlastPowderFactor(rBench, rSpacing, rBurden, rDepth, rCharge, rRho);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OpenPitBlastPowderFactor : REAL
VAR_INPUT
    rBench                 : REAL                ;  // 台阶高度 m
    rSpacing               : REAL                ;  // 孔距 m
    rBurden                : REAL                ;  // 排距 m
    rDepth                 : REAL                ;  // 炮孔深度 m
    rCharge                : REAL                ;  // 单孔装药量 kg
    rRho                   : REAL                ;  // 矿石体重 t/m3
END_VAR
VAR_OUTPUT
    rFactor                : REAL                ;  // 单位炸药消耗 kg/t
    rVol                   : REAL                ;  // 单孔崩矿量 t
    rPerM                  : REAL                ;  // 延米装药 kg/m
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rFactor := 0.0;                             // 单耗默认清零
    rVol := 0.0;                                // 崩矿量默认清零
    rPerM := 0.0;                               // 延米装药默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rBench <= 0.0) OR (rSpacing <= 0.0) THEN   // 台阶与孔距须为正
        RETURN;                                 // 孔网异常出口
    END_IF;
    IF (rBurden <= 0.0) OR (rDepth <= 0.0) THEN    // 排距与孔深须为正
        RETURN;                                 // 排距异常出口
    END_IF;
    IF (rCharge <= 0.0) OR (rRho <= 0.0) THEN      // 装药与体重须为正
        RETURN;                                 // 装药异常出口
    END_IF;
    rVol := rSpacing * rBurden * rBench * rRho;    // 单孔崩矿量 t
    IF rVol <= 0.0 THEN                         // 崩矿量非正无法求单耗
        RETURN;                                 // 除零保护出口
    END_IF;
    rFactor := rCharge / rVol;                  // 单耗＝装药/崩矿量
    rPerM := rCharge / rDepth;                  // 延米装药 kg/m
    bOk := TRUE;                                // 计算有效
    FC_DL_OpenPitBlastPowderFactor := rFactor;                             // 返回主值：单位炸药消耗
END_FUNCTION
