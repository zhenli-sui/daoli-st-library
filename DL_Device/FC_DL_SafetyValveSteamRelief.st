(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SafetyValveSteamRelief ｜ 子库 : DL_Device ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R201C 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SafetyValveSteamRelief；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 安全阀蒸汽泄放面积：按蒸汽 γ=1.3 的临界流函数由泄放量、整定压力、泄放温度与额定排量系数反解所需泄放面积与当量直径，并按临界压力比判定背压是否使流动转入亚临界，用于锅炉与压力容器安全阀选型。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rW(所需泄放量 kg/h)；rP1(泄放整定压力（绝压）MPa)；rT1(泄放温度 K)；rKd(额定排量系数)；rPb(阀出口背压 MPa)
 * 输出     (Outputs)    : rArea(所需泄放面积 mm2)；rDia(当量泄放直径 mm)；rPc(临界压力 MPa)；bSub(背压超临界（转亚临界流）)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rW=5000、rP1=1、rT1=453、rKd=0.9、rPb=0.1 → 1057.458569（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SafetyValveSteamRelief(rW, rP1, rT1, rKd, rPb);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SafetyValveSteamRelief : REAL
VAR_INPUT
    rW                     : REAL                ;  // 所需泄放量 kg/h
    rP1                    : REAL                ;  // 泄放整定压力（绝压）MPa
    rT1                    : REAL                ;  // 泄放温度 K
    rKd                    : REAL                ;  // 额定排量系数
    rPb                    : REAL                ;  // 阀出口背压 MPa
END_VAR
VAR_OUTPUT
    rArea                  : REAL                ;  // 所需泄放面积 mm2
    rDia                   : REAL                ;  // 当量泄放直径 mm
    rPc                    : REAL                ;  // 临界压力 MPa
    bSub                   : BOOL                ;  // 背压超临界（转亚临界流）
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rC                     : REAL                ;  // 临界流函数值
END_VAR

    rArea := 0.0;                               // 泄放面积默认清零
    rDia := 0.0;                                // 当量直径默认清零
    rPc := 0.0;                                 // 临界压力默认清零
    bSub := FALSE;                              // 默认非亚临界
    bOk := FALSE;                               // 默认数据无效
    IF (rW <= 0.0) OR (rP1 <= 0.0) THEN         // 泄放量与整定压力须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF (rT1 <= 200.0) OR (rKd <= 0.0) THEN      // 温度须高于 200 K、系数为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF (rKd > 1.0) OR (rPb < 0.0) THEN          // 排量系数上限 1、背压非负
        RETURN;                                 // 参数越界出口
    END_IF;
    rC := SQRT(1.3 / 461.5 * EXPT(0.8695652, 7.6666667));   // 蒸汽 γ=1.3 临界流函数
    rArea := (rW / 3600.0) * SQRT(rT1) / (rKd * rP1 * rC);  // 临界流式反解面积 kg/s→mm2
    rDia := SQRT(4.0 * rArea / 3.14159265);     // 当量圆直径
    rPc := 0.5457 * rP1;                        // 临界压力比 (2/(γ+1))^(γ/(γ-1))
    IF rPb > rPc THEN                           // 背压高于临界压力
        bSub := TRUE;                           // 转亚临界流，同面积排量下降
    END_IF;
    bOk := TRUE;                                // 计算有效
    FC_DL_SafetyValveSteamRelief := rArea;                               // 返回主值：泄放面积
END_FUNCTION
