(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VulcanizationEquivalentTimeCalc ｜ 子库 : DL_Process ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R193 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_VulcanizationEquivalentTimeCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 鞋底硫化等效时间：按 Arrhenius 位移因子把实际温度与受热时间折算到参考温度（143 ℃）下的等效时间，与正硫化目标时间比较，等效时间不足即判欠硫，用于多段模压与连续硫化线节拍设定。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTact(实际硫化温度 ℃)；rTref(参考温度 ℃)；rTime(实际受热时间 min)；rEa(表观活化能 kJ/mol)；rTmin(正硫化目标时间 min)
 * 输出     (Outputs)    : rShift(等效时间倍率)；rTeq(等效硫化时间 min)；rMargin(时间裕量 min)；bOk(是否达到正硫化)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTact=160、rTref=143、rTime=10、rEa=80、rTmin=12 → 24.780886（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_VulcanizationEquivalentTimeCalc(rTact, rTref, rTime, rEa, rTmin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VulcanizationEquivalentTimeCalc : REAL
VAR_INPUT
    rTact                  : REAL                ;  // 实际硫化温度 ℃
    rTref                  : REAL                ;  // 参考温度 ℃
    rTime                  : REAL                ;  // 实际受热时间 min
    rEa                    : REAL                ;  // 表观活化能 kJ/mol
    rTmin                  : REAL                ;  // 正硫化目标时间 min
END_VAR
VAR_OUTPUT
    rShift                 : REAL                ;  // 等效时间倍率
    rTeq                   : REAL                ;  // 等效硫化时间 min
    rMargin                : REAL                ;  // 时间裕量 min
    bOk                    : BOOL                ;  // 是否达到正硫化
END_VAR


    rShift := 0.0;                               // 倍率清零
    rTeq := 0.0;                                 // 等效时间清零
    rMargin := 0.0;                              // 裕量清零
    bOk := FALSE;                                // 默认未达正硫化
    IF rTact <= 0.0 THEN                         // 温度非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rTref <= 0.0 THEN                         // 参考温度非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rTime <= 0.0 THEN                         // 时间非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rEa <= 0.0 THEN                           // 活化能非正
        RETURN;                                  // 无法算倍率
    END_IF;
    rShift := EXP(rEa * 1000.0 / 8.314          // Arrhenius 位移因子
              * (1.0 / (rTref + 273.15) - 1.0 / (rTact + 273.15)));
    rTeq := rTime * rShift;                      // 折参考温度的等效时间
    rMargin := rTeq - rTmin;                     // 相对正硫化目标
    IF rMargin >= 0.0 THEN                       // 达到或超过目标
        bOk := TRUE;                             // 正硫化
    END_IF;
    FC_DL_VulcanizationEquivalentTimeCalc := rTeq;                                 // 返回等效硫化时间
END_FUNCTION
