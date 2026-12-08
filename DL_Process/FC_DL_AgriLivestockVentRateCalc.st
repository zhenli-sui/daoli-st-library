(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AgriLivestockVentRateCalc
 * 类型 (Type)           : FUNCTION : BOOL
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   畜舍最小通风量计算。
 *   以头均最小/最大通风量为区间，按内外温差线性插值，再按相对湿度做高湿附加，
 *   输出总风量与换气次数，供变频风机分档。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据畜禽舍通风设计的最小通风率区间与高湿附加惯例（ASHRAE 农业篇思路）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 头数 1..200000；温差 0..30 K；湿度 30..100 %
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] nHead             : INT ｜ 存栏头数
// [IN] rMinM3hHead       : REAL ｜ 头均最小通风量 m³/(h·头)
// [IN] rMaxM3hHead       : REAL ｜ 头均最大通风量 m³/(h·头)
// [IN] rTempIn           : REAL ｜ 舍内温度 ℃
// [IN] rTempOut          : REAL ｜ 舍外温度 ℃
// [IN] rRhPct            : REAL ｜ 舍内相对湿度 %
// [OUT] rRateM3h          : REAL ｜ 总通风量 m³/h
// [OUT] rAch              : REAL ｜ 换气次数 次/h
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: k=clamp((Tin-Tout)/20,0,1)；Q=n*(min+k*(max-min))*(1+max(0,RH-60)/200)
// 调用示例 / usage:
//   bOk := FC_DL_AgriLivestockVentRateCalc(1200, 8.0, 60.0, 22.0, 2.0, 75.0, rQ, rAch);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AgriLivestockVentRateCalc : BOOL
VAR_INPUT
        nHead        : INT  ;  // 存栏头数
        rMinM3hHead  : REAL ;  // 头均最小风量 m³/(h·头)
        rMaxM3hHead  : REAL ;  // 头均最大风量 m³/(h·头)
        rTempIn      : REAL ;  // 舍内温度 ℃
        rTempOut     : REAL ;  // 舍外温度 ℃
        rRhPct       : REAL ;  // 相对湿度 %

END_VAR
VAR_OUTPUT
        rRateM3h     : REAL ;  // 总风量 m³/h
        rAch         : REAL ;  // 换气次数 次/h
        bOk          : BOOL ;  // 参数合法

END_VAR
VAR
        rK           : REAL ;  // 插值系数 0..1
        rPerHead     : REAL ;  // 头均风量 m³/h
        rHumAdd      : REAL ;  // 高湿附加系数
END_VAR
        rRateM3h := 0.0;
        rAch := 0.0;
        bOk := FALSE;
        (* 头数与风量区间合法性 *)
        IF nHead <= 0 THEN
            RETURN;
        END_IF;
        IF (rMinM3hHead <= 0.0) OR (rMaxM3hHead < rMinM3hHead) THEN
            RETURN;
        END_IF;
        IF (rRhPct < 0.0) OR (rRhPct > 100.0) THEN
            RETURN;
        END_IF;
        (* 温差 20 K 视为满档，超出按满档处理 *)
        rK := (rTempIn - rTempOut) / 20.0;
        IF rK < 0.0 THEN
            rK := 0.0;
        END_IF;
        IF rK > 1.0 THEN
            rK := 1.0;
        END_IF;
        rPerHead := rMinM3hHead + rK * (rMaxM3hHead - rMinM3hHead);
        (* 湿度超过 60 % 起，每 10 % 附加 5 % 风量除去水汽 *)
        rHumAdd := 1.0;
        IF rRhPct > 60.0 THEN
            rHumAdd := 1.0 + (rRhPct - 60.0) / 200.0;
        END_IF;
        rRateM3h := INT_TO_REAL(nHead) * rPerHead * rHumAdd;
        (* 换气次数按舍容 4 m³/头估算 *)
        rAch := rRateM3h / (INT_TO_REAL(nHead) * 4.0);
        bOk := TRUE;
        FC_DL_AgriLivestockVentRateCalc := bOk;
END_FUNCTION
