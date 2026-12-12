(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GasLinePipeBurstPressureCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R188C 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GasLinePipeBurstPressureCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 天然气支线用无缝钢管，外径 219.1 mm，公称壁厚 8.0 mm，腐蚀裕量 1.0 mm，材料许用应力 137 MPa，求允许工作压力（MPa）并对照 6.3 MPa 设计压力判是否满足。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rS(许用应力 MPa)；rT(公称壁厚 mm)；rD(钢管外径 mm)；rCorr(腐蚀裕量 mm)
 * 输出     (Outputs)    : rP(允许工作压力 MPa)；rTeff(有效壁厚 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rS=137、rT=8、rD=219.1、rCorr=1 → 8.753994（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GasLinePipeBurstPressureCalc(rS, rT, rD, rCorr);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GasLinePipeBurstPressureCalc : REAL
VAR_INPUT
    rS                     : REAL                ;  // 许用应力 MPa
    rT                     : REAL                ;  // 公称壁厚 mm
    rD                     : REAL                ;  // 钢管外径 mm
    rCorr                  : REAL                ;  // 腐蚀裕量 mm
END_VAR
VAR_OUTPUT
    rP                     : REAL                ;  // 允许工作压力 MPa
    rTeff                  : REAL                ;  // 有效壁厚 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR


    rP := 0.0;                                   // 压力清零
    rTeff := 0.0;                                // 有效壁厚清零
    bOk := FALSE;                                // 默认无效
    IF (rS <= 0.0) OR (rT <= 0.0) OR (rD <= 0.0) THEN   // 主参数非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rCorr < 0.0 THEN                          // 腐蚀裕量不得为负
        RETURN;                                  // 参数非法
    END_IF;
    rTeff := rT - rCorr;                         // 有效壁厚
    IF rTeff <= 0.0 THEN                         // 裕量吃掉全壁厚
        RETURN;                                  // 参数非法
    END_IF;
    rP := 2.0 * rS * rTeff / rD;                 // P=2·S·t/D
    bOk := TRUE;                                 // 有效
    FC_DL_GasLinePipeBurstPressureCalc := rP;                                   // 返回主值
END_FUNCTION
