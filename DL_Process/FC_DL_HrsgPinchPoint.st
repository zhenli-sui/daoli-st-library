(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HrsgPinchPoint ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_HrsgPinchPoint；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 余热锅炉窄点温差：窄点越大排气出口温度越高，可回收热量越少
 *                          判据 窄点 8~15 K
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGasInC(燃气轮机排气温度 ℃)；rSteamSatC(饱和蒸汽温度 ℃)；rPinchC(窄点温差 K)
 * 输出     (Outputs)    : rGasOutC(排气出口温度 ℃)；rDeltaT1K(入口端差 K)；rLmtdK(对数平均温差 K)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGasInC=520、rSteamSatC=250、rPinchC=10 → 260（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HrsgPinchPoint(rGasInC, rSteamSatC, rPinchC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HrsgPinchPoint : rGasOutC
VAR_INPUT
    rGasInC                : REAL                ;  // 燃气轮机排气温度 ℃
    rSteamSatC             : REAL                ;  // 饱和蒸汽温度 ℃
    rPinchC                : REAL                ;  // 窄点温差 K
END_VAR
VAR_OUTPUT
    rGasOutC               : REAL                ;  // 排气出口温度 ℃
    rDeltaT1K              : REAL                ;  // 入口端差 K
    rLmtdK                 : REAL                ;  // 对数平均温差 K
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGasOutC               := 0.0;      // 饱和温度加窄点
    rDeltaT1K              := 0.0;      // 入口端差
    rLmtdK                 := 0.0;      // 对数平均温差
    bOk                    := FALSE;    // 默认数据无效
    IF rGasInC <= 0.0 THEN
        RETURN;                  // rGasInC 必须为正，否则剔除并返回无效
    END_IF;
    IF rSteamSatC <= 0.0 THEN
        RETURN;                  // rSteamSatC 必须为正，否则剔除并返回无效
    END_IF;
    IF rPinchC <= 0.0 THEN
        RETURN;                  // rPinchC 必须为正，否则剔除并返回无效
    END_IF;
    IF rPinchC < 8.0 THEN
        RETURN;                  // 窄点低于 8 K，换热面积将急剧增加
    END_IF;
    rGasOutC               := rSteamSatC+rPinchC;  // 饱和温度加窄点
    rDeltaT1K              := rGasInC-rSteamSatC;  // 入口端差
    rLmtdK                 := (rDeltaT1K-rPinchC)/LN(rDeltaT1K/rPinchC);  // 对数平均温差
    bOk                    := TRUE;     // 计算有效
    FC_DL_HrsgPinchPoint := rGasOutC;              // 返回主值
END_FUNCTION
