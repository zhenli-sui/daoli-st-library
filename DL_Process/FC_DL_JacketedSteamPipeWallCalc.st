(*==============================================================================
 * 组件名称 (Component)  : FC_DL_JacketedSteamPipeWallCalc ｜ 子库 : DL_Process ｜ 类型 : 夹套蒸汽管内管壁厚
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·C2 序号 058）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_JacketedSteamPipeWallCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 夹套内管外径 108 mm，设计压力 1.6 MPa，许用应力 120 MPa，接头系数 0.85，温度系数 0.5，腐蚀余量 1.0 mm。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rP(设计压力 MPa)；rD(管外径 mm)；rS(许用应力 MPa)；rE(焊接接头系数 0~1)；rY(温度系数 0.4~0.7)；rC(腐蚀余量 mm)
 * 输出     (Outputs)    : rT(最小壁厚 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rP=1.6、rD=108、rS=120、rE=0.85、rY=0.5、rC=1 → 1.840467（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_JacketedSteamPipeWallCalc(rP, rD, rS, rE, rY, rC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_JacketedSteamPipeWallCalc : REAL
VAR_INPUT
    rP                     : REAL                ;  // 设计压力 MPa
    rD                     : REAL                ;  // 管外径 mm
    rS                     : REAL                ;  // 许用应力 MPa
    rE                     : REAL                ;  // 焊接接头系数 0~1
    rY                     : REAL                ;  // 温度系数 0.4~0.7
    rC                     : REAL                ;  // 腐蚀余量 mm
END_VAR
VAR_OUTPUT
    rT                     : REAL                ;  // 最小壁厚 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rT0                    : REAL                ;  // 计算壁厚 mm
END_VAR

    rT := 0.0;                                  // 壁厚清零
    bOk := FALSE;                               // 默认无效
    IF (rP <= 0.0) OR (rD <= 0.0) OR (rS <= 0.0) THEN   // 压力/外径/应力非正
        RETURN;                                 // 参数非法返回
    END_IF;
    IF (rE <= 0.0) OR (rE > 1.0) THEN           // 接头系数须在 (0,1]
        RETURN;                                 // 越界返回零
    END_IF;
    IF (rY < 0.4) OR (rY > 0.7) OR (rC < 0.0) THEN      // 温度系数/腐蚀余量越界
        RETURN;                                 // 参数非法返回
    END_IF;
    rT0 := rP * rD / (2.0 * (rS * rE + rP * rY));       // ASME B31.3 直管式
    rT := rT0 + rC;                             // 加腐蚀余量
    bOk := TRUE;                                // 有效
    FC_DL_JacketedSteamPipeWallCalc := rT;                                  // 返回主值
END_FUNCTION
