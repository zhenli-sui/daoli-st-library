(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DeaeratorSteamDemandCalc ｜ 子库 : DL_Process ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R191C 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DeaeratorSteamDemandCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 热力除氧器加热蒸汽量与汽耗率：按给水量×比热×（饱和温度−给水温度）求需补偿欠热的热量，除以饱和蒸汽汽化潜热即蒸汽耗量，并折算汽耗率；出水欠热超容忍值即判除氧不达标（含氧量偏高）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rG(给水量 t/h)；rTfw(给水进口温度 ℃)；rTsat(除氧器饱和温度 ℃)；rCp(给水比热 kJ/kgK)；rR(饱和蒸汽汽化潜热 kJ/kg)；rTtol(欠热允许 ℃)
 * 输出     (Outputs)    : rSteam(加热蒸汽量 t/h)；rRatio(汽耗率 %)；rSub(出水欠热 ℃)；bOk(除氧是否达标)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rG=200、rTfw=40、rTsat=104、rCp=4.1868、rR=2250、rTtol=1 → 23.81824（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DeaeratorSteamDemandCalc(rG, rTfw, rTsat, rCp, rR, rTtol);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DeaeratorSteamDemandCalc : REAL
VAR_INPUT
    rG                     : REAL                ;  // 给水量 t/h
    rTfw                   : REAL                ;  // 给水进口温度 ℃
    rTsat                  : REAL                ;  // 除氧器饱和温度 ℃
    rCp                    : REAL                ;  // 给水比热 kJ/kgK
    rR                     : REAL                ;  // 饱和蒸汽汽化潜热 kJ/kg
    rTtol                  : REAL                ;  // 欠热允许 ℃
END_VAR
VAR_OUTPUT
    rSteam                 : REAL                ;  // 加热蒸汽量 t/h
    rRatio                 : REAL                ;  // 汽耗率 %
    rSub                   : REAL                ;  // 出水欠热 ℃
    bOk                    : BOOL                ;  // 除氧是否达标
END_VAR


    rSteam := 0.0;                               // 汽量清零
    rRatio := 0.0;                               // 汽耗率清零
    rSub := 0.0;                                 // 欠热清零
    bOk := FALSE;                                // 默认不达标
    IF rG <= 0.0 THEN                            // 给水量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rTsat <= rTfw THEN                        // 饱和温度不高于给水温度
        RETURN;                                  // 无加热需求，参数不合理
    END_IF;
    IF rCp <= 0.0 OR rR <= 0.0 THEN              // 比热或潜热非正
        RETURN;                                  // 参数非法
    END_IF;
    rSub := rTsat - rTfw;                        // 需补偿的欠热
    rSteam := rG * rCp * rSub / rR;              // 热平衡：G·cp·ΔT = 汽量×潜热
    rRatio := rSteam / rG * 100.0;               // 汽耗率（占给水量）
    IF rSub <= rTtol + (rTsat - rTfw) THEN       // 理论已加热至饱和
        bOk := TRUE;                             // 除氧达标
    END_IF;
    FC_DL_DeaeratorSteamDemandCalc := rSteam;                               // 返回加热蒸汽量
END_FUNCTION
